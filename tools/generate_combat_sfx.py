"""Generates studio-craft fighting-game combat foley & warrior voice/grunt WAVs
for Gunarok using pure Python stdlib (no external dependencies required).

Outputs 22050 Hz 16-bit mono PCM WAV files into assets/audio/sfx/.
"""
import math
import random
import struct
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SFX = ROOT / "assets" / "audio" / "sfx"
SR = 22050


def save_wav(name: str, samples: list[float], gain: float = 0.90) -> None:
    peak = max((abs(s) for s in samples), default=1.0)
    if peak < 1e-6:
        peak = 1.0
    scale = (32767.0 * gain) / peak
    pcm = bytearray()
    for s in samples:
        v = int(max(-32767.0, min(32767.0, s * scale)))
        pcm.extend(struct.pack("<h", v))
    out_path = SFX / name
    out_path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(out_path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(bytes(pcm))
    print(f"wrote {out_path.relative_to(ROOT)} ({len(samples) / SR:.2f}s)")


def biquad_bandpass(samples: list[float], freq: float, q: float) -> list[float]:
    w0 = 2.0 * math.pi * max(40.0, min(freq, SR * 0.45)) / SR
    alpha = math.sin(w0) / (2.0 * max(0.25, q))
    b0 = alpha
    b1 = 0.0
    b2 = -alpha
    a0 = 1.0 + alpha
    a1 = -2.0 * math.cos(w0)
    a2 = 1.0 - alpha
    b0 /= a0; b1 /= a0; b2 /= a0; a1 /= a0; a2 /= a0
    x1 = x2 = y1 = y2 = 0.0
    out = [0.0] * len(samples)
    for i, x0 in enumerate(samples):
        y0 = b0 * x0 + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
        out[i] = y0
        x2, x1 = x1, x0
        y2, y1 = y1, y0
    return out


def one_pole_lp(samples: list[float], cutoff: float) -> list[float]:
    rc = 1.0 / (2.0 * math.pi * max(20.0, cutoff))
    dt = 1.0 / SR
    a = dt / (rc + dt)
    y = 0.0
    out = [0.0] * len(samples)
    for i, x in enumerate(samples):
        y += a * (x - y)
        out[i] = y
    return out


def one_pole_hp(samples: list[float], cutoff: float) -> list[float]:
    lp = one_pole_lp(samples, cutoff)
    return [samples[i] - lp[i] for i in range(len(samples))]


def soft_clip(samples: list[float], drive: float = 1.8) -> list[float]:
    return [math.tanh(s * drive) for s in samples]


def add_reverb(samples: list[float], delays_ms: list[float], decays: list[float], tail_sec: float = 0.22) -> list[float]:
    out = samples + [0.0] * int(SR * tail_sec)
    n = len(out)
    for d_ms, dec in zip(delays_ms, decays):
        d = int(SR * d_ms / 1000.0)
        for i in range(d, n):
            out[i] += out[i - d] * dec
    return out


def mix_layers(*layers: tuple[list[float], float]) -> list[float]:
    n = max(len(arr) for arr, _ in layers)
    out = [0.0] * n
    for arr, g in layers:
        for i, v in enumerate(arr):
            out[i] += v * g
    return out


def synth_vocal_grunt(
    dur: float,
    f0_start: float,
    f0_peak: float,
    f0_end: float,
    formants: list[tuple[float, float, float]],  # (freq, Q, amp)
    breath: float = 0.35,
    growl: float = 0.25,
    attack: float = 0.014,
    peak_pos: float = 0.22,
    seed: int = 1,
    reverb: bool = False,
) -> list[float]:
    """Multi-formant glottal-pulse vocal tract synthesizer for arcade fighting-game
    kiai shouts, effort grunts, pain groans, and echoing K.O. cries!"""
    rng = random.Random(seed)
    n = int(SR * dur)
    src = [0.0] * n
    phase = 0.0
    sub_phase = 0.0
    for i in range(n):
        t = i / SR
        u = i / max(1, n - 1)
        # Pitch contour (natural human effort inflection + slight vocal roughness)
        if u < peak_pos:
            p = u / max(0.01, peak_pos)
            f0 = f0_start + (f0_peak - f0_start) * math.sin(p * math.pi * 0.5)
        else:
            p = (u - peak_pos) / max(0.01, 1.0 - peak_pos)
            f0 = f0_peak + (f0_end - f0_peak) * (p ** 1.25)
        jitter = 1.0 + 0.018 * math.sin(2.0 * math.pi * 29.0 * t + seed) + rng.uniform(-0.012, 0.012)
        f0 *= jitter
        phase = (phase + f0 / SR) % 1.0
        sub_phase = (sub_phase + (f0 * 0.5) / SR) % 1.0

        # Rosenberg-style asymmetric glottal pulse (rich chesty vocal harmonics!)
        if phase < 0.42:
            glottal = 0.5 * (1.0 - math.cos(math.pi * phase / 0.42))
        elif phase < 0.62:
            glottal = math.cos(math.pi * 0.5 * (phase - 0.42) / 0.20)
        else:
            glottal = 0.0
        glottal = (glottal * 2.0 - 0.55)
        # Add rough throat growl / subharmonic grit
        growl_wave = (1.0 if sub_phase < 0.5 else -1.0) * 0.35 * growl
        asp = rng.uniform(-1.0, 1.0) * breath

        # Amplitude envelope
        if t < attack:
            amp = t / max(0.001, attack)
        else:
            rem = (t - attack) / max(0.001, dur - attack)
            amp = max(0.0, (1.0 - rem) ** 1.35)
        src[i] = (glottal + growl_wave + asp) * amp

    # Filter through vocal tract formants (F1 chest/mouth, F2 vowel, F3 bite/presence)
    voiced_layers = []
    for f_hz, q_val, f_amp in formants:
        voiced_layers.append((biquad_bandpass(src, f_hz, q_val), f_amp))
    # Add aspirated breath rush through upper throat band
    breath_only = [rng.uniform(-1.0, 1.0) * (1.0 - i / max(1, n)) * breath for i in range(n)]
    voiced_layers.append((biquad_bandpass(breath_only, 2100.0, 1.8), 0.32))

    out = mix_layers(*voiced_layers)
    out = soft_clip(out, 2.2)
    if reverb:
        out = add_reverb(out, [28.0, 53.0, 89.0], [0.36, 0.25, 0.18], 0.36)
    return out


def make_all_sfx() -> None:
    rng = random.Random(2026)

    # =========================================================================
    # 1. WEAPON SWINGS & MOVEMENT FOLEY
    # =========================================================================
    # Sharp steel blade whoosh (katana / gladius / kampilan)
    n = int(SR * 0.18)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    blade_air = biquad_bandpass(raw, 1950.0, 1.4)
    blade_sing = [math.sin(2.0 * math.pi * (2400.0 - 1100.0 * (i / n)) * (i / SR)) * math.exp(-i / (SR * 0.06)) for i in range(n)]
    blade_env = [math.sin(math.pi * (i / n)) ** 0.75 * math.exp(-i / (SR * 0.085)) for i in range(n)]
    save_wav("whoosh_blade.wav", mix_layers(
        ([blade_air[i] * blade_env[i] for i in range(n)], 1.0),
        ([blade_sing[i] * blade_env[i] for i in range(n)], 0.26),
    ), 0.78)

    # Heavy axe / spear / hammer wind cleave
    n = int(SR * 0.25)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    heavy_air = biquad_bandpass(raw, 480.0, 1.1)
    high_air = biquad_bandpass(raw, 1400.0, 1.5)
    e = [math.sin(math.pi * (i / n)) ** 0.85 for i in range(n)]
    save_wav("whoosh_heavy_weapon.wav", mix_layers(
        ([heavy_air[i] * e[i] for i in range(n)], 1.0),
        ([high_air[i] * e[i] for i in range(n)], 0.42),
    ), 0.82)

    # Snappy rush-dash burst
    n = int(SR * 0.14)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    dash_n = biquad_bandpass(raw, 920.0, 1.2)
    dash_sub = [math.sin(2.0 * math.pi * (140.0 - 60.0 * (i / n)) * (i / SR)) * math.exp(-i / (SR * 0.04)) for i in range(n)]
    e = [min(1.0, i / (SR * 0.012)) * math.exp(-i / (SR * 0.048)) for i in range(n)]
    save_wav("dash_whoosh.wav", mix_layers(
        ([dash_n[i] * e[i] for i in range(n)], 0.9),
        (dash_sub, 0.45),
    ), 0.68)

    # =========================================================================
    # 2. STUDIO-GRADE HIT IMPACTS, WEAPON SLASHES, PARRY CLANG & GUARD CRUSH
    # =========================================================================
    # Light blade slash hit
    n = int(SR * 0.17)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    bp_hi = biquad_bandpass(raw, 3400.0, 1.6)
    cut_hi = [bp_hi[i] * math.exp(-i / (SR * 0.028)) for i in range(n)]
    body = [math.sin(2.0 * math.pi * (190.0 * math.exp(-i / (SR * 0.03)) + 65.0) * (i / SR)) * math.exp(-i / (SR * 0.042)) for i in range(n)]
    steel = [math.sin(2.0 * math.pi * 2860.0 * (i / SR)) * math.exp(-i / (SR * 0.032)) for i in range(n)]
    save_wav("hit_slash_light.wav", soft_clip(mix_layers((cut_hi, 0.85), (body, 0.95), (steel, 0.25)), 1.9), 0.88)

    # Heavy blade cleave hit (meaty cut + sub-bass punch + katana ring!)
    n = int(SR * 0.28)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    bp_rip = biquad_bandpass(raw, 2600.0, 1.2)
    lp_cr = one_pole_lp(raw, 900.0)
    rip = [bp_rip[i] * math.exp(-i / (SR * 0.045)) for i in range(n)]
    crunch = [lp_cr[i] * math.exp(-i / (SR * 0.065)) for i in range(n)]
    sub = [math.sin(2.0 * math.pi * (150.0 * math.exp(-i / (SR * 0.045)) + 44.0) * (i / SR)) * math.exp(-i / (SR * 0.085)) for i in range(n)]
    ring = [(math.sin(2.0 * math.pi * 2180.0 * (i / SR)) + 0.6 * math.sin(2.0 * math.pi * 3340.0 * (i / SR))) * math.exp(-i / (SR * 0.085)) for i in range(n)]
    save_wav("hit_slash_heavy.wav", soft_clip(mix_layers((sub, 1.15), (rip, 0.85), (crunch, 0.72), (ring, 0.26)), 2.2), 0.94)

    # Brutal blunt / fist / hammer heavy crunch (Tekken bone-shaker!)
    n = int(SR * 0.26)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    hp_sn = one_pole_hp(raw, 1100.0)
    bp_mt = biquad_bandpass(raw, 420.0, 0.9)
    snap = [hp_sn[i] * math.exp(-i / (SR * 0.015)) for i in range(n)]
    meat = [bp_mt[i] * math.exp(-i / (SR * 0.055)) for i in range(n)]
    sub = [math.sin(2.0 * math.pi * (135.0 * math.exp(-i / (SR * 0.038)) + 38.0) * (i / SR)) * math.exp(-i / (SR * 0.095)) for i in range(n)]
    save_wav("hit_blunt_heavy.wav", soft_clip(mix_layers((sub, 1.3), (meat, 0.95), (snap, 0.85)), 2.4), 0.95)

    # Explosive Counter-Hit bass drop + shock crack!
    n = int(SR * 0.36)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    hp_ck = one_pole_hp(raw, 1600.0)
    boom = [math.sin(2.0 * math.pi * (180.0 * math.exp(-i / (SR * 0.055)) + 34.0) * (i / SR)) * math.exp(-i / (SR * 0.14)) for i in range(n)]
    crack = [hp_ck[i] * math.exp(-i / (SR * 0.024)) for i in range(n)]
    ping = [(math.sin(2.0 * math.pi * 1120.0 * (i / SR)) + 0.5 * math.sin(2.0 * math.pi * 2240.0 * (i / SR))) * math.exp(-i / (SR * 0.11)) for i in range(n)]
    save_wav("hit_counter.wav", soft_clip(mix_layers((boom, 1.3), (crack, 1.0), (ping, 0.38)), 2.3), 0.95)

    # Sekiro / SF3 Perfect Parry Steel Clang!
    n = int(SR * 0.42)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    clang_partials = [(1046.0, 1.0, 0.22), (1648.0, 0.85, 0.18), (2490.0, 0.65, 0.14), (3710.0, 0.42, 0.09), (4890.0, 0.25, 0.06)]
    metal = [0.0] * n
    for f, a, dec in clang_partials:
        for i in range(n):
            t = i / SR
            metal[i] += math.sin(2.0 * math.pi * f * t) * a * math.exp(-t / dec)
    hp_ic = one_pole_hp(raw, 1800.0)
    impact_click = [hp_ic[i] * math.exp(-i / (SR * 0.012)) for i in range(n)]
    low_punch = [math.sin(2.0 * math.pi * 140.0 * (i / SR)) * math.exp(-i / (SR * 0.035)) for i in range(n)]
    save_wav("parry_clang.wav", soft_clip(mix_layers((metal, 0.95), (impact_click, 0.9), (low_punch, 0.65)), 1.7), 0.92)

    # Guard Crush shield-shatter boom
    n = int(SR * 0.44)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    hp_sh = one_pole_hp(raw, 1400.0)
    shatter = [hp_sh[i] * math.exp(-i / (SR * 0.09)) for i in range(n)]
    glass = [(math.sin(2.0 * math.pi * 1740.0 * (i / SR)) + math.sin(2.0 * math.pi * 2930.0 * (i / SR))) * math.exp(-i / (SR * 0.07)) for i in range(n)]
    drop = [math.sin(2.0 * math.pi * (120.0 * math.exp(-i / (SR * 0.08)) + 32.0) * (i / SR)) * math.exp(-i / (SR * 0.17)) for i in range(n)]
    save_wav("hit_guard_crush.wav", soft_clip(mix_layers((drop, 1.25), (shatter, 0.95), (glass, 0.42)), 2.2), 0.94)

    # Chunky bronze/wood shield block
    n = int(SR * 0.18)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    bp_nh = biquad_bandpass(raw, 1200.0, 1.4)
    thud = [math.sin(2.0 * math.pi * (240.0 * math.exp(-i / (SR * 0.02)) + 90.0) * (i / SR)) * math.exp(-i / (SR * 0.045)) for i in range(n)]
    clack = [(math.sin(2.0 * math.pi * 780.0 * (i / SR)) + 0.55 * math.sin(2.0 * math.pi * 1490.0 * (i / SR))) * math.exp(-i / (SR * 0.035)) for i in range(n)]
    noise_hit = [bp_nh[i] * math.exp(-i / (SR * 0.022)) for i in range(n)]
    save_wav("shield_block.wav", soft_clip(mix_layers((thud, 1.0), (clack, 0.65), (noise_hit, 0.55)), 1.8), 0.84)

    # Wall bounce slam
    n = int(SR * 0.34)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    lp_rb = one_pole_lp(raw, 720.0)
    wall_sub = [math.sin(2.0 * math.pi * (110.0 * math.exp(-i / (SR * 0.06)) + 34.0) * (i / SR)) * math.exp(-i / (SR * 0.12)) for i in range(n)]
    rubble = [lp_rb[i] * math.exp(-i / (SR * 0.11)) for i in range(n)]
    save_wav("wall_bounce.wav", soft_clip(mix_layers((wall_sub, 1.2), (rubble, 0.9)), 2.0), 0.90)

    # Seize grab lock
    n = int(SR * 0.15)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    bp_cl = biquad_bandpass(raw, 840.0, 1.1)
    cloth = [bp_cl[i] * math.exp(-i / (SR * 0.045)) for i in range(n)]
    pop = [math.sin(2.0 * math.pi * (180.0 - 90.0 * (i / n)) * (i / SR)) * math.exp(-i / (SR * 0.035)) for i in range(n)]
    save_wav("seize_grab.wav", soft_clip(mix_layers((cloth, 0.85), (pop, 0.95)), 1.7), 0.82)

    # =========================================================================
    # 3. CHARACTER VOICE GRUNTS, EFFORT SHOUTS, HURT GROANS & WAR CRIES!
    # =========================================================================
    # Light attack quick martial exhalation ("HUH!" / "TSH!")
    save_wav("voice_grunt_light_1.wav", synth_vocal_grunt(
        dur=0.14, f0_start=142.0, f0_peak=178.0, f0_end=128.0,
        formants=[(640.0, 4.5, 1.0), (1180.0, 5.5, 0.72), (2450.0, 7.0, 0.38)],
        breath=0.42, growl=0.20, attack=0.010, peak_pos=0.25, seed=11
    ), 0.78)
    save_wav("voice_grunt_light_2.wav", synth_vocal_grunt(
        dur=0.13, f0_start=158.0, f0_peak=194.0, f0_end=136.0,
        formants=[(580.0, 4.5, 1.0), (1420.0, 6.0, 0.68), (2620.0, 7.5, 0.42)],
        breath=0.48, growl=0.18, attack=0.008, peak_pos=0.20, seed=17
    ), 0.78)

    # Heavy attack / Skill kiai shout ("HAAH!" / "HYAAH!")
    save_wav("voice_grunt_heavy_1.wav", synth_vocal_grunt(
        dur=0.26, f0_start=146.0, f0_peak=216.0, f0_end=132.0,
        formants=[(740.0, 4.2, 1.0), (1240.0, 5.2, 0.82), (2550.0, 6.5, 0.50)],
        breath=0.36, growl=0.34, attack=0.015, peak_pos=0.24, seed=23
    ), 0.86)
    save_wav("voice_grunt_heavy_2.wav", synth_vocal_grunt(
        dur=0.29, f0_start=134.0, f0_peak=198.0, f0_end=118.0,
        formants=[(690.0, 4.0, 1.0), (1140.0, 5.0, 0.78), (2380.0, 6.5, 0.46)],
        breath=0.34, growl=0.40, attack=0.018, peak_pos=0.28, seed=31
    ), 0.86)

    # Hurt / Hitstun pain grunts ("UGH!" / "GAH!")
    save_wav("voice_hurt_light.wav", synth_vocal_grunt(
        dur=0.17, f0_start=168.0, f0_peak=152.0, f0_end=108.0,
        formants=[(560.0, 4.5, 1.0), (1050.0, 5.5, 0.74), (2250.0, 7.0, 0.34)],
        breath=0.46, growl=0.32, attack=0.009, peak_pos=0.16, seed=41
    ), 0.80)
    save_wav("voice_hurt_heavy.wav", synth_vocal_grunt(
        dur=0.28, f0_start=182.0, f0_peak=166.0, f0_end=96.0,
        formants=[(700.0, 4.0, 1.0), (1160.0, 5.2, 0.78), (2420.0, 6.8, 0.44)],
        breath=0.40, growl=0.44, attack=0.012, peak_pos=0.18, seed=47
    ), 0.86)

    # Dramatic echoing K.O. defeat cry ("GAAAHHH...!")
    save_wav("voice_ko.wav", synth_vocal_grunt(
        dur=0.62, f0_start=196.0, f0_peak=224.0, f0_end=84.0,
        formants=[(760.0, 3.8, 1.0), (1220.0, 4.8, 0.82), (2520.0, 6.2, 0.48)],
        breath=0.38, growl=0.48, attack=0.018, peak_pos=0.18, seed=59, reverb=True
    ), 0.90)

    # Ultimate Battle Cry — Mortal Warrior ("RRRAAAHH!!")
    save_wav("voice_ult_mortal.wav", synth_vocal_grunt(
        dur=0.52, f0_start=148.0, f0_peak=238.0, f0_end=154.0,
        formants=[(780.0, 3.8, 1.0), (1280.0, 4.8, 0.86), (2640.0, 6.0, 0.56)],
        breath=0.34, growl=0.46, attack=0.022, peak_pos=0.34, seed=67, reverb=True
    ), 0.92)

    # Ultimate Battle Cry — Mythic God (deep thunderous double-octave sovereign roar!)
    god_hi = synth_vocal_grunt(
        dur=0.62, f0_start=106.0, f0_peak=156.0, f0_end=96.0,
        formants=[(640.0, 3.6, 1.0), (1120.0, 4.6, 0.84), (2360.0, 6.0, 0.52)],
        breath=0.32, growl=0.58, attack=0.028, peak_pos=0.36, seed=73, reverb=True
    )
    god_lo = synth_vocal_grunt(
        dur=0.62, f0_start=64.0, f0_peak=88.0, f0_end=58.0,
        formants=[(420.0, 3.4, 1.0), (880.0, 4.5, 0.72), (1800.0, 6.0, 0.36)],
        breath=0.22, growl=0.65, attack=0.032, peak_pos=0.36, seed=79, reverb=True
    )
    save_wav("voice_ult_god.wav", soft_clip(mix_layers((god_hi, 0.85), (god_lo, 0.72)), 1.9), 0.94)

    # Heroic Victory War Cry!
    save_wav("voice_victory.wav", synth_vocal_grunt(
        dur=0.44, f0_start=152.0, f0_peak=218.0, f0_end=168.0,
        formants=[(740.0, 4.0, 1.0), (1260.0, 5.0, 0.80), (2580.0, 6.2, 0.50)],
        breath=0.30, growl=0.32, attack=0.020, peak_pos=0.38, seed=83, reverb=True
    ), 0.88)


if __name__ == "__main__":
    make_all_sfx()
    print("Generated all 20 Gunarok combat foley & warrior voice WAV files!")
