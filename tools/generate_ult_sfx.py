"""Ultimate sound effects that match each fighter's ultimate + personality.

    /tmp/gunarok_tools_venv/bin/python tools/generate_ult_sfx.py

Writes into assets/audio/sfx:
  sfx_caesar_royal   brass fanfare (Roman cornu/tuba) + timpani   - Caesar's call to arms
  sfx_caesar_march   a legion of hobnailed sandals + lorica rattle - Legion's March
  sfx_tiger_summon   growl -> full tiger roar + fire whoosh        - Nai Khanom Tom's tiger appears
  sfx_zeus_charge    rising static + sky rumble                    - Zeus gathers the storm
  sfx_zeus_storm     three skybolt cracks + rolling thunder        - Thunderbolt of Olympus
  sfx_simo_aim       bolt-action rack + scope tick                 - Simo lines up the shot (calm)
  sfx_simo_shot      sniper crack + outdoor echo + bolt + casing   - White Death
"""
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from voice_dsp import (RNG, SR, bandpass, contour, drive, fade, highpass, lowpass, mix_at, noise,  # noqa: E402
                       normalize, reverb, save_wav, voice)

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "audio" / "sfx"


def env_exp(n, decay, attack=0.002):
    t = np.arange(n) / SR
    e = np.exp(-t / decay)
    a = max(1, int(attack * SR))
    e[:a] *= np.linspace(0, 1, a)
    return e


def sine_sweep(f0, f1, dur, decay):
    n = int(dur * SR)
    f = np.geomspace(f0, f1, n)
    return np.sin(np.cumsum(2 * np.pi * f / SR)) * env_exp(n, decay)


def thump(freq=62, dur=0.22, decay=0.07):
    return sine_sweep(freq * 1.6, freq * 0.7, dur, decay)


def noise_hit(dur, lo, hi, decay):
    n = int(dur * SR)
    return bandpass(noise(n), lo, hi) * env_exp(n, decay, 0.001)


def metal_ring(freqs, dur, decay, amp=1.0):
    n = int(dur * SR)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for f in freqs:
        out += np.sin(2 * np.pi * f * t + RNG.uniform(0, 6.28)) * np.exp(-t / (decay * RNG.uniform(0.7, 1.2)))
    return out / max(1, len(freqs)) * amp


# ------------------------------------------------------------------ Caesar
def caesar_march():
    steps, gap, t0 = 8, 0.30, 0.05
    out = np.zeros(int(SR * (t0 + steps * gap + 0.9)))
    for i in range(steps):
        g = 0.45 + 0.55 * (i / (steps - 1))  # legion approaches: crescendo
        left = i % 2 == 0
        base = t0 + i * gap
        step = np.zeros(int(SR * 0.5))
        for s in range(16):  # 16 soldiers hitting the ground a hair apart
            off = abs(RNG.normal(0, 0.016))
            amp = RNG.uniform(0.6, 1.0)
            step = mix_at(step, thump(RNG.uniform(52, 78), 0.24, 0.065), off, 0.85 * amp)
            step = mix_at(step, noise_hit(0.12, 120, 700, 0.04), off, 0.6 * amp)
            step = mix_at(step, noise_hit(0.05, 1800, 5200, 0.011), off + 0.004, 0.35 * amp)  # hobnails on stone
            if RNG.random() < 0.7:  # lorica segmentata / armour rattle
                step = mix_at(step, metal_ring(RNG.uniform(2500, 6800, 3), 0.25, 0.05), off + 0.01, 0.07 * amp)
        # shield-boss slap on the left foot
        if left:
            step = mix_at(step, thump(160, 0.15, 0.03), 0.02, 0.35)
            step = mix_at(step, metal_ring([410, 880, 1330], 0.4, 0.09), 0.015, 0.14)
        out = mix_at(out, step, base, g)
    # distant pila / spear shafts knocking in rhythm
    for i in range(steps):
        out = mix_at(out, noise_hit(0.08, 700, 2400, 0.02), t0 + i * gap + gap / 2, 0.08 + 0.05 * i / steps)
    out = lowpass(out, 7500)
    return reverb(out, 0.14, 0.55, 3000)


def brass(freq, dur, amp=1.0, bright=1.0, vib=5.0):
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = freq * (1 + 0.004 * np.clip(t / 0.25, 0, 1) * np.sin(2 * np.pi * vib * t))
    ph = np.cumsum(2 * np.pi * f / SR)
    swell = np.clip(t / 0.07, 0, 1) ** 0.6  # lip-attack bloom
    sig = np.zeros(n)
    for k in range(1, 15):
        if k * freq > 0.45 * SR:
            break
        harm = (1.0 / k ** 0.75) * (swell ** (0.4 + 0.12 * k)) * np.clip(bright * 1.15 - k * 0.045, 0.1, 1.2)
        sig += harm * np.sin(k * ph + 0.2 * k)
    sig += 0.05 * bandpass(noise(n), 1500, 5000) * (1 - swell)  # chiff
    e = np.clip(t / 0.03, 0, 1) * np.clip((dur - t) / 0.09, 0, 1)
    return sig * e * amp / 3.0


def timpani(freq=98, dur=0.9):
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = freq * (1 + 0.5 * np.exp(-t / 0.03))
    body = np.sin(np.cumsum(2 * np.pi * f / SR)) * np.exp(-t / 0.28)
    body += 0.4 * np.sin(np.cumsum(2 * np.pi * f * 1.5 / SR)) * np.exp(-t / 0.18)
    return body + np.pad(0.5 * noise_hit(0.06, 200, 1500, 0.012), (0, n - int(0.06 * SR)))


def caesar_royal():
    C4, G4, C5, E5, G5 = 261.63, 392.0, 523.25, 659.25, 783.99
    D4, F4, A4 = 293.66, 349.23, 440.0
    out = np.zeros(int(SR * 3.2))
    seq = [  # (start, dur, [freqs])
        (0.00, 0.17, [G4, C4]), (0.20, 0.17, [G4, C4]), (0.40, 0.55, [C5, G4, C4]),
        (1.05, 0.17, [E5, C5]), (1.25, 0.17, [E5, C5]), (1.45, 1.25, [G5, E5, C5, C4]),
    ]
    for st, d, fs in seq:
        for j, f in enumerate(fs):
            out = mix_at(out, brass(f, d, 1.0 if j == 0 else 0.65, 1.0 if st < 1.4 else 1.1), st, 1.0)
    out = mix_at(out, timpani(98), 0.0, 0.8)
    out = mix_at(out, timpani(98), 0.40, 0.6)
    out = mix_at(out, timpani(98), 1.45, 0.9)
    out = mix_at(out, timpani(73.4), 1.45, 0.7)
    out = mix_at(out, metal_ring([3200, 4900, 6100], 0.5, 0.2), 1.45, 0.05)
    return reverb(out, 0.30, 1.3, 4200)


# ------------------------------------------------------------------ Nai Khanom Tom
def tiger_summon():
    growl = voice(0.55, [(0, 78), (1, 64)], [(0, "o"), (1, "u")], [(0, 0), (0.2, 0.8), (0.8, 0.9), (1, 0)],
                  rough=1.0, breath=0.3, drv=2.2, fscale=1.7, bite=0.1, vib=(24, 0.06, 0.0), jitter=0.04, seed=71)
    roar = voice(1.45, [(0, 165), (0.10, 235), (0.40, 205), (0.75, 150), (1, 92)],
                 [(0, "a"), (0.35, "ah"), (0.7, "a"), (1, "o")], [(0, 0), (0.04, 1), (0.6, 0.95), (1, 0)],
                 rough=0.7, breath=0.3, drv=2.6, fscale=1.75, bite=0.35, vib=(27, 0.05, 0.1), jitter=0.05, seed=72)
    roar = roar + 0.5 * highpass(roar, 1800)
    n = int(SR * 2.4)
    out = np.zeros(n)
    out = mix_at(out, growl / (np.max(np.abs(growl)) + 1e-9), 0.0, 0.55)
    out = mix_at(out, roar / (np.max(np.abs(roar)) + 1e-9), 0.38, 1.0)
    # blaze underneath: whooshing flames + embers
    t = np.arange(n) / SR
    fire = bandpass(noise(n), 180, 3200) * (np.clip(t / 0.3, 0, 1) ** 1.2) * np.exp(-np.clip(t - 0.4, 0, None) / 0.9)
    out += 0.28 * fire / (np.max(np.abs(fire)) + 1e-9)
    for _ in range(46):
        st = RNG.uniform(0.2, 2.1)
        out = mix_at(out, noise_hit(0.03, 1500, 7000, 0.006), st, RNG.uniform(0.04, 0.16) * np.exp(-st / 1.4))
    out = mix_at(out, thump(48, 0.5, 0.14), 0.38, 0.55)  # chest-shaking landing boom
    return reverb(out, 0.16, 0.7, 3800)


# ------------------------------------------------------------------ Zeus
def crack(dur=0.5, power=1.0):
    n = int(SR * dur)
    c = highpass(noise(n), 900) * env_exp(n, 0.035, 0.0005)
    c += 0.7 * bandpass(noise(n), 200, 2200) * env_exp(n, 0.09, 0.0005)
    tear = bandpass(noise(n), 2500, 9500) * env_exp(n, 0.22, 0.0005)
    gate = (np.sin(2 * np.pi * 90 * np.arange(n) / SR) > RNG.uniform(-0.2, 0.2)).astype(float)
    c += 0.5 * tear * (0.4 + 0.6 * gate)
    c += 0.9 * thump(52, dur, 0.12)
    return c * power


def rumble(dur):
    n = int(SR * dur)
    t = np.arange(n) / SR
    r = lowpass(noise(n), 260) + 0.5 * lowpass(noise(n), 90) * 2
    roll = np.zeros(n)
    for _ in range(9):  # rolling echoes of the strike across the sky
        st = RNG.uniform(0, dur * 0.7)
        roll += np.exp(-np.abs(t - st) / RNG.uniform(0.18, 0.5)) * RNG.uniform(0.3, 1.0)
    r *= roll / roll.max() * np.exp(-t / (dur * 0.55)) * np.clip(t / 0.08, 0, 1)
    return r


def zeus_storm():
    out = np.zeros(int(SR * 3.6))
    for i, st in enumerate((0.10, 0.34, 0.60)):
        out = mix_at(out, crack(0.6, 0.7 + 0.2 * i if i < 2 else 1.25), st, 1.0)
        out = mix_at(out, thump(40, 0.9, 0.2), st, 0.6 + 0.2 * i)
    out = mix_at(out, rumble(3.2), 0.2, 1.3)
    # crackling afterglow of electricity along the ground
    for _ in range(60):
        st = RNG.uniform(0.3, 1.8)
        out = mix_at(out, noise_hit(0.025, 2500, 9000, 0.005), st, RNG.uniform(0.05, 0.25) * np.exp(-(st - 0.3) / 1.0))
    return reverb(out, 0.22, 1.5, 3000)


def zeus_charge():
    n = int(SR * 1.1)
    t = np.arange(n) / SR
    buzz = bandpass(noise(n), 1800, 8500) * (0.3 + 0.7 * (np.sin(2 * np.pi * (60 + 80 * t) * t) > 0))
    buzz *= np.clip(t / 1.0, 0, 1) ** 2
    sub = lowpass(noise(n), 120) * np.clip(t / 0.9, 0, 1) * 2.5
    hum = np.sin(2 * np.pi * (80 + 160 * t ** 2) * t) * np.clip(t / 1.0, 0, 1) * 0.5
    out = 0.5 * buzz / (np.max(np.abs(buzz)) + 1e-9) + 0.5 * sub / (np.max(np.abs(sub)) + 1e-9) + 0.35 * hum
    return fade(out, 0.01, 0.12)


# ------------------------------------------------------------------ Simo Häyhä (cold, calm, mechanical)
def bolt_throw(up=True):
    """one bolt action: lift-and-pull-back (up) or push-forward-and-lock (down)"""
    out = np.zeros(int(SR * 0.3))
    if up:
        out = mix_at(out, metal_ring([2300, 3700, 5200], 0.12, 0.018), 0.0, 0.9)
        out = mix_at(out, noise_hit(0.14, 1500, 5500, 0.03), 0.02, 0.35)  # slide
        out = mix_at(out, metal_ring([1500, 2600], 0.14, 0.03), 0.16, 0.8)
    else:
        out = mix_at(out, noise_hit(0.12, 1500, 5500, 0.03), 0.0, 0.35)
        out = mix_at(out, metal_ring([1700, 2900, 4300], 0.13, 0.02), 0.11, 0.95)
        out = mix_at(out, thump(120, 0.08, 0.02), 0.115, 0.4)
    return out


def simo_aim():
    out = np.zeros(int(SR * 0.85))
    out = mix_at(out, bolt_throw(True), 0.0, 0.9)
    out = mix_at(out, bolt_throw(False), 0.30, 0.9)
    out = mix_at(out, metal_ring([4300], 0.05, 0.012), 0.66, 0.35)  # scope lock tick
    out = mix_at(out, noise_hit(0.2, 200, 900, 0.07), 0.45, 0.04)   # slow exhale
    return lowpass(out, 9000)


def simo_shot():
    n = int(SR * 3.4)
    out = np.zeros(n)
    sh = highpass(noise(int(SR * 0.4)), 700) * env_exp(int(SR * 0.4), 0.014, 0.0003)
    sh += 0.9 * bandpass(noise(int(SR * 0.4)), 150, 1800) * env_exp(int(SR * 0.4), 0.06, 0.0003)
    sh += 1.1 * thump(58, 0.4, 0.09)
    out = mix_at(out, sh, 0.05, 1.0)
    # supersonic crack + bullet zing fading down range
    zing = sine_sweep(3600, 700, 0.5, 0.18) * 0.12
    out = mix_at(out, zing, 0.09, 1.0)
    # long open-air echo (valley / frozen forest)
    for d, g in ((0.22, 0.45), (0.51, 0.3), (0.9, 0.2), (1.4, 0.12)):
        out = mix_at(out, lowpass(sh, 2200 / (1 + d)), 0.05 + d, g)
    out = reverb(out, 0.35, 1.8, 2600)
    out = np.pad(out, (0, max(0, int(SR * 4.2) - len(out))))
    # unhurried: cycle the bolt, casing tinkles on the ground
    out = mix_at(out, bolt_throw(True), 1.15, 0.7)
    out = mix_at(out, metal_ring([3900, 5600], 0.25, 0.07), 1.28, 0.35)  # case ejects
    out = mix_at(out, bolt_throw(False), 1.55, 0.7)
    for st, g in ((1.42, 0.30), (1.50, 0.18), (1.55, 0.10)):
        out = mix_at(out, metal_ring([4200, 6100], 0.12, 0.03), st + 0.12, g)
    return out[: int(SR * 3.0)]


def main():
    jobs = {
        "sfx_caesar_march": (caesar_march(), 0.95, 3.5),
        "sfx_caesar_royal": (caesar_royal(), 0.95, 3.9),
        "sfx_tiger_summon": (tiger_summon(), 0.98, 3.0),
        "sfx_zeus_storm": (zeus_storm(), 0.98, 4.2),
        "sfx_zeus_charge": (zeus_charge(), 0.8, 1.1),
        "sfx_simo_aim": (simo_aim(), 0.7, 0.85),
        "sfx_simo_shot": (simo_shot(), 0.95, 3.0),
    }
    for name, (x, peak, max_len) in jobs.items():
        x = fade(x[: int(max_len * SR)], 0.002, min(0.5, max_len * 0.2))
        save_wav(OUT / f"{name}.wav", x, peak)
        print(name, round(len(x) / SR, 2), "s")


if __name__ == "__main__":
    main()
