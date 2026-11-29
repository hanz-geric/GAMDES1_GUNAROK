"""Generates Gunarok's God Power, Ultimate Spectacle, Signature Skill, Tag Switch,
and Tekken Slow-Mo SFX WAV files using pure Python stdlib.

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


def save_wav(name: str, samples: list[float], gain: float = 0.92) -> None:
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


def biquad_bp(samples: list[float], freq: float, q: float) -> list[float]:
    w0 = 2.0 * math.pi * max(35.0, min(freq, SR * 0.45)) / SR
    alpha = math.sin(w0) / (2.0 * max(0.25, q))
    b0, b1, b2 = alpha, 0.0, -alpha
    a0, a1, a2 = 1.0 + alpha, -2.0 * math.cos(w0), 1.0 - alpha
    b0 /= a0; b1 /= a0; b2 /= a0; a1 /= a0; a2 /= a0
    x1 = x2 = y1 = y2 = 0.0
    out = [0.0] * len(samples)
    for i, x0 in enumerate(samples):
        y0 = b0 * x0 + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
        out[i] = y0
        x2, x1 = x1, x0
        y2, y1 = y1, y0
    return out


def lp(samples: list[float], cutoff: float) -> list[float]:
    rc = 1.0 / (2.0 * math.pi * max(20.0, cutoff))
    dt = 1.0 / SR
    a = dt / (rc + dt)
    y = 0.0
    out = [0.0] * len(samples)
    for i, x in enumerate(samples):
        y += a * (x - y)
        out[i] = y
    return out


def hp(samples: list[float], cutoff: float) -> list[float]:
    low = lp(samples, cutoff)
    return [samples[i] - low[i] for i in range(len(samples))]


def soft_clip(samples: list[float], drive: float = 2.0) -> list[float]:
    return [math.tanh(s * drive) for s in samples]


def reverb(samples: list[float], delays_ms: list[float], decays: list[float], tail: float = 0.30) -> list[float]:
    out = samples + [0.0] * int(SR * tail)
    n = len(out)
    for d_ms, dec in zip(delays_ms, decays):
        d = int(SR * d_ms / 1000.0)
        for i in range(d, n):
            out[i] += out[i - d] * dec
    return out


def mix(*layers: tuple[list[float], float]) -> list[float]:
    n = max(len(a) for a, _ in layers)
    out = [0.0] * n
    for a, g in layers:
        for i, v in enumerate(a):
            out[i] += v * g
    return out


def make_power_sfx() -> None:
    rng = random.Random(777)

    # 1. Fiery Tiger Roar (Nai Khanom Tom) — ferocious growling formant roar + blazing fire whoosh!
    dur = 0.85
    n = int(SR * dur)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    roar_src = [0.0] * n
    ph = 0.0
    for i in range(n):
        t = i / SR
        u = i / n
        f0 = 115.0 + 48.0 * math.sin(u * math.pi * 0.9) - 38.0 * u
        ph = (ph + f0 / SR) % 1.0
        saw = (2.0 * ph - 1.0) + 0.55 * math.sin(2.0 * math.pi * 24.0 * t) * (2.0 * ph - 1.0)
        e = min(1.0, t / 0.04) * ((1.0 - u) ** 1.15)
        roar_src[i] = (saw * 0.8 + raw[i] * 0.65) * e
    f1 = biquad_bp(roar_src, 420.0, 2.8)
    f2 = biquad_bp(roar_src, 980.0, 3.2)
    fire = biquad_bp([raw[i] * math.sin(math.pi * (i / n)) ** 0.7 for i in range(n)], 1500.0, 1.1)
    save_wav("sfx_tiger_roar.wav", reverb(soft_clip(mix((f1, 1.2), (f2, 0.9), (fire, 0.55)), 2.4), [34, 68], [0.32, 0.20], 0.28), 0.94)

    # 2. Spirit Warhorse Charge (Crazy Horse) — ghostly stallion whinny + thundering hoofbeats!
    dur = 0.95
    n = int(SR * dur)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    whinny = [0.0] * n
    ph = 0.0
    for i in range(n):
        t = i / SR
        if t < 0.52:
            u = t / 0.52
            f0 = 620.0 + 260.0 * math.sin(u * math.pi * 1.15) - 240.0 * u + 45.0 * math.sin(2.0 * math.pi * 16.0 * t)
            ph = (ph + f0 / SR) % 1.0
            e = min(1.0, t / 0.03) * ((1.0 - u) ** 0.9)
            whinny[i] = (math.sin(2.0 * math.pi * ph) + 0.45 * math.sin(4.0 * math.pi * ph) + 0.25 * raw[i]) * e
    whinny_f = biquad_bp(whinny, 1150.0, 2.6)
    hooves = [0.0] * n
    for beat_t in (0.04, 0.16, 0.29, 0.41, 0.54, 0.66, 0.79):
        start = int(beat_t * SR)
        for k in range(int(0.09 * SR)):
            idx = start + k
            if idx < n:
                kt = k / SR
                hooves[idx] += (math.sin(2.0 * math.pi * (95.0 * math.exp(-kt / 0.025) + 42.0) * kt) * math.exp(-kt / 0.032) + raw[idx] * 0.25 * math.exp(-kt / 0.015))
    wind = biquad_bp([raw[i] * math.sin(math.pi * (i / n)) for i in range(n)], 780.0, 1.3)
    save_wav("sfx_horse_gallop.wav", reverb(soft_clip(mix((whinny_f, 1.05), (hooves, 1.15), (wind, 0.35)), 2.0), [42, 85], [0.28, 0.18], 0.26), 0.92)

    # 3. Phalanx Spear Barrage (Leonidas) — cascading metallic spear whistles + bronze shield-wall slam!
    dur = 0.72
    n = int(SR * dur)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    spears = [0.0] * n
    for st in (0.0, 0.08, 0.16, 0.25, 0.34, 0.44):
        idx0 = int(st * SR)
        for k in range(int(0.18 * SR)):
            idx = idx0 + k
            if idx < n:
                kt = k / SR
                f = 2200.0 * math.exp(-kt / 0.09) + 650.0
                spears[idx] += (math.sin(2.0 * math.pi * f * kt) * 0.35 + raw[idx] * 0.5) * math.sin(math.pi * (k / (0.18 * SR)))
    spears_f = biquad_bp(spears, 2100.0, 1.4)
    slam = [math.sin(2.0 * math.pi * (150.0 * math.exp(-i / (SR * 0.04)) + 52.0) * (i / SR)) * math.exp(-i / (SR * 0.11)) for i in range(n)]
    bronze = [(math.sin(2.0 * math.pi * 680.0 * (i / SR)) + 0.6 * math.sin(2.0 * math.pi * 1190.0 * (i / SR))) * math.exp(-i / (SR * 0.14)) for i in range(n)]
    save_wav("sfx_phalanx_spears.wav", soft_clip(mix((spears_f, 0.95), (slam, 1.15), (bronze, 0.42)), 2.0), 0.92)

    # 4. Void Iaido Sword Storm (Musashi / Caesar) — lightning-fast multi-blade zip + resonant katana chime!
    dur = 0.65
    n = int(SR * dur)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    zips = [0.0] * n
    for st, base_f in ((0.0, 2600.0), (0.09, 3100.0), (0.19, 2850.0), (0.31, 3550.0)):
        idx0 = int(st * SR)
        for k in range(int(0.14 * SR)):
            idx = idx0 + k
            if idx < n:
                kt = k / SR
                zips[idx] += (raw[idx] * 0.8 + 0.45 * math.sin(2.0 * math.pi * (base_f - 1100.0 * kt) * kt)) * math.exp(-kt / 0.038)
    zips_f = biquad_bp(zips, 2900.0, 1.3)
    chime = [(math.sin(2.0 * math.pi * 1760.0 * (i / SR)) + 0.55 * math.sin(2.0 * math.pi * 3520.0 * (i / SR))) * math.exp(-i / (SR * 0.22)) for i in range(n)]
    save_wav("sfx_sword_storm.wav", reverb(soft_clip(mix((zips_f, 1.05), (chime, 0.35)), 1.9), [25, 55], [0.25, 0.15], 0.22), 0.90)

    # 5. Mactan Tidal Wave (Lapu-Lapu) — roaring ocean surge + steel kampilan slash!
    dur = 0.78
    n = int(SR * dur)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    wave_e = [math.sin(math.pi * (i / n)) ** 0.7 for i in range(n)]
    lp_surf = lp(raw, 520.0)
    bp_surf = biquad_bp(raw, 2200.0, 0.9)
    surf_lo = [lp_surf[i] * wave_e[i] for i in range(n)]
    surf_hi = [bp_surf[i] * (math.sin(math.pi * (i / n)) ** 1.4) for i in range(n)]
    slash = [math.sin(2.0 * math.pi * (1800.0 - 900.0 * (i / n)) * (i / SR)) * math.exp(-i / (SR * 0.08)) for i in range(n)]
    save_wav("sfx_tidal_wave.wav", soft_clip(mix((surf_lo, 1.15), (surf_hi, 0.72), (slash, 0.45)), 1.9), 0.90)

    # 6. Valhalla Viking Warhorn (Ragnar) — deep booming Nordic Gjallarhorn blast!
    dur = 0.92
    n = int(SR * dur)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    horn = [0.0] * n
    for i in range(n):
        t = i / SR
        u = i / n
        f = 110.0 * (1.0 + 0.015 * math.sin(2.0 * math.pi * 5.0 * t)) - 6.0 * u
        e = min(1.0, t / 0.08) * ((1.0 - max(0.0, u - 0.65) / 0.35) ** 1.1)
        val = (math.sin(2.0 * math.pi * f * t)
               + 0.75 * math.sin(2.0 * math.pi * f * 2.0 * t)
               + 0.48 * math.sin(2.0 * math.pi * f * 3.0 * t)
               + 0.25 * math.sin(2.0 * math.pi * f * 5.0 * t)
               + 0.14 * raw[i])
        horn[i] = val * e
    horn_f = lp(horn, 1300.0)
    save_wav("sfx_viking_warhorn.wav", reverb(soft_clip(horn_f, 2.2), [45, 92, 145], [0.38, 0.26, 0.18], 0.40), 0.92)

    # 7. White Death Sniper Lock + Supersonic Boom (Simo Hayha)
    dur = 0.72
    n = int(SR * dur)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    lock_ping = [math.sin(2.0 * math.pi * 2637.0 * (i / SR)) * math.exp(-i / (SR * 0.07)) if i < int(0.16 * SR) else 0.0 for i in range(n)]
    crack = hp(raw, 1400.0)
    shot = [0.0] * n
    s0 = int(0.08 * SR)
    for i in range(s0, n):
        kt = (i - s0) / SR
        shot[i] = crack[i] * math.exp(-kt / 0.022) + 0.8 * math.sin(2.0 * math.pi * (190.0 * math.exp(-kt / 0.03) + 42.0) * kt) * math.exp(-kt / 0.09)
    save_wav("sfx_sniper_deadeye.wav", reverb(soft_clip(mix((lock_ping, 0.42), (shot, 1.25)), 2.4), [65, 135], [0.32, 0.20], 0.30), 0.94)

    # 8. Zeus Olympus Thunderclap — colossal sky-rending lightning bolt + crackling plasma!
    dur = 1.05
    n = int(SR * dur)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    hp_r = hp(raw, 2200.0)
    lp_r = lp(raw, 340.0)
    zap = [hp_r[i] * math.exp(-i / (SR * 0.07)) * (1.0 + 0.6 * math.sin(2.0 * math.pi * 48.0 * (i / SR))) for i in range(n)]
    rumble = [lp_r[i] * min(1.0, i / (SR * 0.02)) * math.exp(-i / (SR * 0.42)) for i in range(n)]
    sub = [math.sin(2.0 * math.pi * (140.0 * math.exp(-i / (SR * 0.09)) + 34.0) * (i / SR)) * math.exp(-i / (SR * 0.32)) for i in range(n)]
    save_wav("sfx_zeus_thunder.wav", reverb(soft_clip(mix((zap, 1.05), (rumble, 1.25), (sub, 1.15)), 2.3), [55, 118], [0.35, 0.24], 0.35), 0.95)

    # 9. Thor Mjolnir Cataclysm — earth-shattering anvil hammer strike + Bifrost thunder!
    dur = 0.88
    n = int(SR * dur)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    hp_arc = hp(raw, 2000.0)
    anvil = [(math.sin(2.0 * math.pi * 520.0 * (i / SR)) + 0.7 * math.sin(2.0 * math.pi * 1090.0 * (i / SR)) + 0.45 * math.sin(2.0 * math.pi * 1840.0 * (i / SR))) * math.exp(-i / (SR * 0.24)) for i in range(n)]
    sub = [math.sin(2.0 * math.pi * (160.0 * math.exp(-i / (SR * 0.05)) + 36.0) * (i / SR)) * math.exp(-i / (SR * 0.22)) for i in range(n)]
    arc = [hp_arc[i] * math.exp(-i / (SR * 0.10)) for i in range(n)]
    save_wav("sfx_thor_mjolnir.wav", reverb(soft_clip(mix((sub, 1.3), (anvil, 0.82), (arc, 0.72)), 2.3), [42, 90], [0.34, 0.22], 0.32), 0.95)

    # 10. Susanoo Tempest — howling hurricane gale + slashing storm-katana resonance!
    dur = 0.84
    n = int(SR * dur)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    gale = biquad_bp([raw[i] * math.sin(math.pi * (i / n)) ** 0.65 for i in range(n)], 860.0, 2.2)
    whistle = [math.sin(2.0 * math.pi * (780.0 + 420.0 * math.sin(math.pi * (i / n))) * (i / SR)) * math.sin(math.pi * (i / n)) ** 1.1 for i in range(n)]
    bp_bl = biquad_bp(raw, 3100.0, 1.5)
    blade = [bp_bl[i] * math.exp(-i / (SR * 0.14)) for i in range(n)]
    save_wav("sfx_susanoo_tempest.wav", reverb(soft_clip(mix((gale, 1.15), (whistle, 0.42), (blade, 0.78)), 2.0), [36, 78], [0.32, 0.20], 0.28), 0.92)

    # 11. Anubis Scales of Duat — eerie resonant underworld gong + spectral soul siphon!
    dur = 0.95
    n = int(SR * dur)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    gong = [0.0] * n
    for f, a, dec in ((146.8, 1.0, 0.45), (219.0, 0.65, 0.36), (311.0, 0.48, 0.28), (442.0, 0.30, 0.20), (622.0, 0.18, 0.14)):
        for i in range(n):
            t = i / SR
            gong[i] += math.sin(2.0 * math.pi * f * t + 0.35 * math.sin(2.0 * math.pi * 6.0 * t)) * a * math.exp(-t / dec)
    whisper = biquad_bp([raw[i] * math.sin(math.pi * (i / n)) for i in range(n)], 1650.0, 3.0)
    save_wav("sfx_anubis_curse.wav", reverb(soft_clip(mix((gong, 1.05), (whisper, 0.55)), 1.9), [52, 112], [0.40, 0.28], 0.42), 0.92)

    # 12. Simultaneous ULTIMATE CLASH! — colossal dual-energy bass-drop + shock crackle!
    dur = 0.85
    n = int(SR * dur)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    hp_sp = hp(raw, 1800.0)
    drop = [math.sin(2.0 * math.pi * (240.0 * math.exp(-i / (SR * 0.08)) + 32.0) * (i / SR)) * math.exp(-i / (SR * 0.35)) for i in range(n)]
    spark = [hp_sp[i] * math.exp(-i / (SR * 0.18)) for i in range(n)]
    ring = [(math.sin(2.0 * math.pi * 880.0 * (i / SR)) + 0.6 * math.sin(2.0 * math.pi * 1320.0 * (i / SR))) * math.exp(-i / (SR * 0.28)) for i in range(n)]
    save_wav("sfx_ult_clash.wav", reverb(soft_clip(mix((drop, 1.35), (spark, 0.95), (ring, 0.45)), 2.4), [38, 82], [0.34, 0.22], 0.30), 0.96)

    # 13. Tekken Tag Mid-Match Switch — crisp chime + velocity flash whoosh!
    dur = 0.34
    n = int(SR * dur)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    bp_wh = biquad_bp(raw, 1450.0, 1.2)
    whoosh = [bp_wh[i] * math.sin(math.pi * (i / n)) ** 0.8 for i in range(n)]
    chime = [0.0] * n
    for i in range(n):
        t = i / SR
        f = 784.0 if t < 0.08 else 1174.6
        chime[i] = math.sin(2.0 * math.pi * f * t) * math.exp(-t / 0.12)
    save_wav("sfx_tag_switch.wav", soft_clip(mix((whoosh, 0.95), (chime, 0.65)), 1.6), 0.88)

    # 14. Tekken Final-Hit Slow-Mo Heartbeat Drop ("BWOOOM!")
    dur = 0.78
    n = int(SR * dur)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    lp_air = lp(raw, 280.0)
    bwoom = [math.sin(2.0 * math.pi * (155.0 * math.exp(-i / (SR * 0.18)) + 34.0) * (i / SR)) * min(1.0, i / (SR * 0.025)) * math.exp(-i / (SR * 0.36)) for i in range(n)]
    air = [lp_air[i] * math.exp(-i / (SR * 0.28)) for i in range(n)]
    save_wav("sfx_tekken_slowmo.wav", soft_clip(mix((bwoom, 1.35), (air, 0.65)), 2.0), 0.94)


if __name__ == "__main__":
    make_power_sfx()
    print("Generated all 14 Gunarok God Power, Ultimate & Tag SFX WAVs!")
