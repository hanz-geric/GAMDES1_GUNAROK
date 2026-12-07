#!/usr/bin/env python3
"""Gunarok VOICE DIRECTOR - one command, every champion voice line with real emotion + impact.

Why this exists
---------------
The old pack mixed different sources (ElevenLabs screams, flat edge-tts, a formant synth), so a
champion never sounded like one person and the lines had no emotion.

What this does
--------------
* Uses ONE ElevenLabs actor per champion for EVERY voiced line (pick, victory, KO, ult, clash), with one shared pitch/formant grade, so pick / win / KO / ult / clash
  all sound like the same person.
* Directs each line with emotion (ElevenLabs v3 audio tags like [shouting] [grunts] [pained]);
  falls back to eleven_multilingual_v2 automatically if v3 is not on your plan.
* 1 take per line by default (saves credits); --takes 2 generates two and keeps the more intense one.
* Adds impact in mastering: hard transient, chest thump, parallel saturation, per-kind loudness.
* Voices exist ONLY for: character select (announcer + pick), ultimate (solo + clash), and the
  Victory / Defeat screens (the 'win' line of the champion who won).  Attacks, hurt and KO use the
  old non-verbal grunts/screams already in assets/audio/sfx.
* Ultimates are mastered as screams: light compression (keeps the dynamics = emotion) and the old
  scream (assets/audio/sfx/voice_ult_*.wav) layered underneath for body and impact.
* The name announcer is mastered quiet, tight (no dead air) and with a small room, not a big hall.
* Caches raw takes in tools/_elevenlabs_cache, so re-tuning the mastering costs 0 credits
  (--remaster).

Usage (from the GAMDES1_GUNAROK folder)
---------------------------------------
    export ELEVENLABS_API_KEY="sk_..."
    python3 tools/elevenlabs_voice_director.py                 # pick, win, ult, clash + name announcer
    python3 tools/elevenlabs_voice_director.py --dry-run       # show lines + credit estimate only
    python3 tools/elevenlabs_voice_director.py --only zeus,thor
    python3 tools/elevenlabs_voice_director.py --takes 2        # 2 takes per line, keeps the better one
    python3 tools/elevenlabs_voice_director.py --remaster      # re-master cached takes, no API
    python3 tools/elevenlabs_voice_director.py --kinds announcer   # only the name announcer
    python3 tools/elevenlabs_voice_director.py --only ko --kinds ko_call   # the announcer's "K.O.!" (about 8 credits)
    python3 tools/elevenlabs_voice_director.py --list-voices   # see voices your plan can use
    python3 tools/elevenlabs_voice_director.py --recast thor=VOICE_ID,announcer=VOICE_ID

Needs: python3, numpy, ffmpeg (brew install ffmpeg).
"""
import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
import urllib.error
import urllib.request
import wave
import zlib
from pathlib import Path

import numpy as np

TOOLS = Path(__file__).resolve().parent
ROOT = TOOLS.parent
VOICE_DIR = ROOT / "assets" / "audio" / "voice"
CACHE_DIR = TOOLS / "_elevenlabs_cache"
SR = 44100
BASE_URL = os.environ.get("ELEVENLABS_BASE_URL", "https://api.elevenlabs.io").rstrip("/")
FALLBACK_VOICE = "N2lVS1w4EtoT3dr4eOWO"  # Callum - premade, works on the free plan

# ---------------------------------------------------------------------------------------------
# CASTING.  12 DIFFERENT ElevenLabs premade voices (free-plan safe): 11 champions + announcer.
# rate/bass/echo = character grade (pitch/formant drop, chest EQ, room) applied to EVERY line of
# that champion so pick / victory / KO / ult / clash all sound like the same person.
# body = chest-thump frequency (Hz).  Nai Khanom Tom has NO spoken voice: he is all kiai
# (tools/generate_nai_kiai.py), so he is not cast here.
# ---------------------------------------------------------------------------------------------
CAST = {
    "zeus":          dict(voice="pqHfZKP75CvOlQylNhV4", rate=0.85, bass=7.5, echo="65|145:0.35|0.18", body=52),   # Bill
    "anubis":        dict(voice="nPczCjzI2devNBz1zQrb", rate=0.80, bass=7.5, echo="75|160:0.40|0.22", body=46),   # Brian
    "thor":          dict(voice="IKne3meq5aSn9XLyUdCD", rate=0.87, bass=7.0, echo="58|125:0.30|0.16", body=55),   # Charlie
    "ragnar":        dict(voice="N2lVS1w4EtoT3dr4eOWO", rate=0.94, bass=5.5, echo="48|105:0.26|0.14", body=60),   # Callum
    # Leonidas has NO generated voice any more (V15): select / ult / clash / victory use the old scream.
    "susanoo":       dict(voice="TX3LPaxmHKxFdv7VOQHJ", rate=0.92, bass=5.5, echo="55|120:0.30|0.15", body=56),   # Liam
    "musashi":       dict(voice="bIHbv24MWmeRgasZH58o", rate=0.95, bass=4.5, echo="32|72:0.16|0.08", body=62),    # Will
    "simo_hayha":    dict(voice="SAz9YHcvj6GT2YYXdXww", rate=0.97, bass=3.0, echo="30|70:0.10|0.05", body=60),    # River
    "julius_caesar": dict(voice="JBFqnCBsd6RMkjVDRZzb", rate=0.96, bass=5.0, echo="42|95:0.24|0.12", body=60),    # George
    "crazy_horse":   dict(voice="iP95p4xoKVk53GoZ742B", rate=0.97, bass=4.5, echo="55|120:0.28|0.14", body=64),   # Chris
    # Lapu-Lapu: a DATU (chieftain) of Mactan -> deep, hard warrior voice
    "lapu_lapu":     dict(voice="CwhRBWXzGAHq8TQ4Fs17", rate=0.86, bass=7.0, echo="48|105:0.26|0.13", body=54),   # Roger
}
# The name-call announcer: the ORIGINAL voice + grade; V11 only makes it quieter and removes the dead air between words.
ANNOUNCER = dict(voice="onwK4e9ZLuTAKqWW03F9", rate=0.88, bass=7.0, echo="90|190|310:0.45|0.30|0.18", body=50)  # Daniel (original voice grade)
QUIET = {"simo_hayha"}  # deadpan sniper: no screaming, no chest thump, low level

# ---------------------------------------------------------------------------------------------
# DIRECTION.  [tags] = emotion/performance for ElevenLabs v3 (stripped automatically for v2).
# Only the lines you asked for: character select (pick), ultimate + clash, and 'win' (played on the Victory
# screen for the winner and on the Defeat screen for the champion who beat you).
# Attacks / hurt / KO are NOT voiced (the game uses the old grunts and screams).
# ---------------------------------------------------------------------------------------------
LINES = {
    "zeus": {
        "pick": "[booming, regal, godly] I am Zeus... king of the gods.",
        "win": "[deep, smug, triumphant, thunderous] Kneel... before the sky.",
        "ult": "[screaming at the top of his lungs, godly fury, voice cracking with power] KNEEL BEFORE OLYMPUS!! [roars] AAAAAGH!!",
        "clash": "[straining, furious, thunderous, shouting through effort] THE SKY IS MINE!! [roars] RAAAAGH!!",
    },
    "anubis": {
        "pick": "[low, ominous, whispering] Your heart... will be weighed.",
        "win": "[calm, cold, satisfied, ominous] The scales... have spoken.",
        "ult": "[screaming, ancient fury, raw] FACE JUDGMENT!! [roars] AAAAAGH!!",
        "clash": "[straining, savage, shouting through effort] THE SCALES CLAIM YOUR SOUL!! [roars]",
    },
    "thor": {
        "pick": "[booming, laughing, cocky] Who dares challenge the god of thunder?!",
        "win": "[laughing heartily, triumphant, booming] HAHAHA! A worthy foe!",
        "ult": "[screaming, thunderous battle rage, raw, voice breaking] FOR ASGARD!! [roars] RAAAAAGH!!",
        "clash": "[straining, furious, shouting through effort] MJOLNIR!! STRIKE!! [roars]",
    },
    "ragnar": {
        "pick": "[fierce, grinning, wild] Odin! Watch me fight!",
        "win": "[roaring laughter, triumphant, drunk on victory] SKAL! Tonight... we feast!",
        "ult": "[screaming, berserker rage, raw, hoarse] TO VALHALLA!! [roars] RAAAAAGH!!",
        "clash": "[straining, wild, shouting through gritted teeth] FOR ODIN!! [roars] RAAAH!!",
    },
    # Leonidas, Crazy Horse and Nai Khanom Tom have NO ElevenLabs lines: the game uses their old screams / kiai instead.
    # Susanoo (the Orochi Tempest god): Japanese only.
    "susanoo": {
        "pick": "[intense, proud, storm] 素戔嗚尊、参る。",
        "win": "[triumphant, wild, exhilarated] 我が嵐、見たか！",
        "ult": "[screaming, storm god, raging, raw] 嵐よ、荒れ狂え！！天叢雲剣！！ [roars]",
        "clash": "[straining, raging, shouting through effort] 草薙剣！！嵐よ、起これ！！ [roars]",
    },
    # Musashi speaks ONLY Japanese (no English words spliced in).
    "musashi": {
        "pick": "[calm, deadly, cold] 二天一流、宮本武蔵。参る。",
        "win": "[quiet, calm, respectful] 剣の道に、終わりはない。",
        "ult": "[screaming, cold fury, razor-sharp, raw] 二天一流！！奥義、二天一閃！！ [roars]",
        "clash": "[straining, razor-sharp, shouting through effort] 斬る！！ [roars] せいやあああ！！",
    },
    "simo_hayha": {
        "pick": "[whispers, deadpan] Valmis.",
        "win": "[quiet, flat, cold] Hyvä.",
        "ult": "[whispers, deadpan, cold] Yksi laukaus.",
    },
    "julius_caesar": {
        "pick": "[imperial, proud] Veni. Vidi. Vici.",
        "win": "[triumphant, regal, booming] Veni, vidi... VICI!",
        "ult": "[screaming, war cry, raw, hoarse] CHAAAARGE!! [roars] FOR ROME!!",
        "clash": "[straining, rallying the legion, shouting through effort] LEGION!! CHAAAARGE!! [roars]",
    },
    "lapu_lapu": {
        "pick": "[deep, fierce, defiant, warrior chieftain] Ako ang datu ng Mactan!",
        "win": "[triumphant, deep, proud, roaring] Malaya ang Mactan!",
        "ult": "[screaming, deep warrior roar, raw] PARA SA MACTAN!! [roars] AAAAAGH!!",
        "clash": "[straining, unbreakable, shouting through effort] WALANG AATRAS!! [roars]",
    },
}
ANN_LINES = {
    "zeus": "ZEUS!", "anubis": "ANUBIS!", "thor": "THOR!", "ragnar": "RAGNAR!",
    "leonidas": "LEO-NAY-DAS!", "susanoo": "SUSANOO!", "musashi": "MIYAMOTO... MUSASHI!",
    "simo_hayha": "SIMO HÄYHÄ!", "julius_caesar": "JULIUS... CAESAR!",
    "crazy_horse": "CRAZY... HORSE!", "lapu_lapu": "LAH-poo... LAH-poo!", "nai_khanom_tom": "NAI... KHANOM... TOM!",
    "dev_kei": "KEI!", "dev_king": "KING!", "dev_kharl": "KHARL!", "dev_jenny": "JENNY!", "dev_hans": "HANS!",
    "magellan": "FERDINAND... MAGELLAN!", "genghis_khan": "GENGHIS... KHAN!", "sun_tzu": "SUN... TZU!",
    "jack_the_ripper": "JACK... THE RIPPER!", "joan_of_arc": "JOAN... OF ARC!", "wojtek": "CORPORAL... VOY-TEK!", "poseidon": "PO-SEI-DON!",
}
# Same wording + tags as before, so the existing takes are reused (0 credits).  Only mastering changed.
ANN_TAGS = "[shouting, huge arena fighting-game announcer, booming, dramatic] "
# The announcer's "K.O.!" shout (Street Fighter / Tekken style).  Played with assets/audio/sfx/sfx_ko_hit.wav
# (tools/generate_ko_sfx.py) by AudioManager.play_ko().  Written "KAY-OH" so the letters are always read out loud.
KO_CALL = {"ko": "[shouting, huge arena fighting-game announcer, booming, dramatic, powerful] KAY-OH!"}
KO_ECHO = "110|230|380:0.50|0.34|0.20"
ANN_KEEP = set(ANN_LINES)
ANN_TAGS_KEEP = ANN_TAGS
ANN_DIR = ROOT / "assets" / "audio" / "announcer"
SFX_DIR = ROOT / "assets" / "audio" / "sfx"
ULT_LAYER_DB = 9.0  # old scream under ult/clash, this many dB below the voice (None = off). --ult-layer-db / --no-ult-layer

# ---------------------------------------------------------------------------------------------
# Per-kind performance settings + mastering.
# stab: v3 stability (0.0 creative = most emotional).  style: v2 exaggeration.
# trans: first-ms transient gain.  thump: chest thump level.  breath: breath-snap level.
# ---------------------------------------------------------------------------------------------
ENERGETIC = dict(stab=0.0, style=1.0)
# comp = (ratio, makeup dB) for the ffmpeg grade.  Screams get a LIGHT compressor so the performance keeps its dynamics.
KIND = {
    # pick = the champion's character-select line.  V15: mastered to the SAME loudness as the name announcer
    # (target_rms / peak below are identical), and maxlen is a safety net only (the tail is trimmed, never chopped).
    "pick":       dict(**ENERGETIC, maxlen=7.0, peak=0.60, punch=0.0, thump=0.0, breath=0.00, trans=1.0, takes=1,
                       comp=(3.0, 2.0), target_rms=-16.0, tail=True),
    "win":        dict(**ENERGETIC, maxlen=5.0, peak=0.94, punch=0.35, thump=0.10, breath=0.00, trans=1.20, takes=1, tail=True),
    "ko":         dict(**ENERGETIC, maxlen=3.4, peak=0.94, punch=0.30, thump=0.26, breath=0.00, trans=1.20, takes=1),
    "ult":        dict(**ENERGETIC, maxlen=4.6, peak=0.97, punch=0.30, thump=0.30, breath=0.00, trans=1.45, takes=1,
                       comp=(2.2, 1.5), scream=True, tail=True),
    "clash":      dict(**ENERGETIC, maxlen=4.6, peak=0.97, punch=0.30, thump=0.30, breath=0.00, trans=1.45, takes=1,
                       comp=(2.2, 1.5), scream=True, tail=True),
    # announcer: quiet + tight.  target_rms is in dBFS.  V15: pauses between the words of a name are removed BEFORE the
    # room echo is added (the echo used to fill every gap, so the old gap-squeezer never saw them), and the end of the
    # name is no longer chopped (Musashi's "-shi"): longer tail, lower trim floor, longer fade.
    "announcer":  dict(**ENERGETIC, maxlen=4.5, peak=0.60, punch=0.0, thump=0.08, breath=0.00, trans=1.10, takes=1,
                       comp=(3.0, 2.0), target_rms=-16.0, tighten=True, tail=True),
    # the announcer's K.O. shout: loud, punchy, big room, the end is never chopped
    "ko_call":    dict(**ENERGETIC, maxlen=2.4, peak=0.97, punch=0.35, thump=0.40, breath=0.00, trans=1.50, takes=1,
                       comp=(2.5, 2.0), tail=True),
    # legacy kinds (no longer voiced in-game, still available with --kinds)
    "light1":     dict(**ENERGETIC, maxlen=0.60, peak=0.92, punch=0.55, thump=0.10, breath=0.22, trans=1.45, takes=1),
    "light2":     dict(**ENERGETIC, maxlen=0.60, peak=0.92, punch=0.55, thump=0.10, breath=0.22, trans=1.45, takes=1),
    "heavy1":     dict(**ENERGETIC, maxlen=1.05, peak=0.97, punch=0.85, thump=0.24, breath=0.30, trans=1.70, takes=1),
    "heavy2":     dict(**ENERGETIC, maxlen=1.05, peak=0.97, punch=0.85, thump=0.24, breath=0.30, trans=1.70, takes=1),
    "hurt_light": dict(**ENERGETIC, maxlen=0.75, peak=0.90, punch=0.50, thump=0.08, breath=0.15, trans=1.40, takes=1),
    "hurt_heavy": dict(**ENERGETIC, maxlen=1.30, peak=0.95, punch=0.70, thump=0.16, breath=0.18, trans=1.60, takes=1),
}
DEFAULT_KINDS = ["pick", "win", "ult", "clash", "announcer", "ko_call"]
SCORED = set(KIND)  # every kind: generate 2 takes, keep the more intense performance
TIGHT = {"light1", "light2", "heavy1", "heavy2", "hurt_light", "hurt_heavy"}  # crush dead air


# =============================================================================================
# ElevenLabs client
# =============================================================================================
class ApiError(Exception):
    pass


def strip_tags(text):
    return re.sub(r"\s+", " ", re.sub(r"\[[^\]]*\]", "", text)).strip()


class Client:
    def __init__(self, api_key, force_v2=False):
        self.key = api_key
        self.force_v2 = force_v2
        self.v3_ok = not force_v2
        self.v3_full_settings = True
        self.dead_voices = {}

    def _post(self, voice_id, text, model, settings, seed):
        url = f"{BASE_URL}/v1/text-to-speech/{voice_id}?output_format=mp3_44100_128"
        body = {"text": text, "model_id": model, "voice_settings": settings}
        if seed is not None:
            body["seed"] = int(seed)
        req = urllib.request.Request(
            url, data=json.dumps(body).encode("utf-8"), method="POST",
            headers={"xi-api-key": self.key, "Content-Type": "application/json", "Accept": "audio/mpeg"})
        with urllib.request.urlopen(req, timeout=90) as resp:
            return resp.read()

    def _try(self, voice_id, text, model, settings, seed):
        for wait in (0, 2, 5):
            if wait:
                time.sleep(wait)
            try:
                return self._post(voice_id, text, model, settings, seed)
            except urllib.error.HTTPError as e:
                detail = e.read().decode("utf-8", "replace")[:300]
                if e.code == 401:
                    raise SystemExit("ElevenLabs rejected the API key (401). Check ELEVENLABS_API_KEY.")
                if e.code == 429:
                    continue
                raise ApiError(f"{e.code} {detail}")
        raise ApiError("429 rate limited")

    def tts(self, voice_id, text_v3, kind, seed):
        k = KIND[kind]
        voice_id = self.dead_voices.get(voice_id, voice_id)
        ladder = []
        if self.v3_ok:
            if self.v3_full_settings:
                ladder.append(("v3full", "eleven_v3", text_v3,
                               {"stability": k["stab"], "similarity_boost": 0.8,
                                "style": k["style"], "use_speaker_boost": True}))
            ladder.append(("v3min", "eleven_v3", text_v3, {"stability": k["stab"]}))
        ladder.append(("v2", "eleven_multilingual_v2", strip_tags(text_v3),
                       {"stability": 0.18 if k["stab"] == 0.0 else 0.38, "similarity_boost": 0.8,
                        "style": k["style"], "use_speaker_boost": True}))
        last = None
        for tag, model, text, settings in ladder:
            try:
                try:
                    return self._try(voice_id, text, model, settings, seed), model
                except ApiError as e:
                    msg = str(e)
                    if msg.startswith("402") and voice_id != FALLBACK_VOICE:
                        print(f"    ! voice {voice_id} needs a paid plan, using fallback voice")
                        self.dead_voices[voice_id] = FALLBACK_VOICE
                        voice_id = FALLBACK_VOICE
                        return self._try(voice_id, text, model, settings, seed), model
                    raise
            except ApiError as e:
                last = e
                if tag == "v3full":
                    self.v3_full_settings = False
                elif tag == "v3min":
                    self.v3_ok = False
                    print("    ! eleven_v3 not available on this plan, using multilingual_v2")
        raise ApiError(f"all models failed: {last}")


def get_quota(api_key):
    try:
        req = urllib.request.Request(f"{BASE_URL}/v1/user/subscription", headers={"xi-api-key": api_key})
        with urllib.request.urlopen(req, timeout=20) as r:
            d = json.loads(r.read())
        return int(d["character_limit"]) - int(d["character_count"]), int(d["character_limit"])
    except Exception:
        return None


def list_voices(api_key):
    req = urllib.request.Request(f"{BASE_URL}/v1/voices", headers={"xi-api-key": api_key})
    with urllib.request.urlopen(req, timeout=30) as r:
        data = json.loads(r.read())
    print(f"{'NAME':22s} {'VOICE_ID':24s} CATEGORY     TRAITS")
    for v in sorted(data.get("voices", []), key=lambda v: v.get("name", "")):
        lab = v.get("labels") or {}
        traits = ", ".join(str(lab[k]) for k in ("gender", "age", "accent", "descriptive", "use_case") if lab.get(k))
        print(f"{v.get('name', '?')[:22]:22s} {v.get('voice_id', '?'):24s} {str(v.get('category', ''))[:12]:12s} {traits}")


# =============================================================================================
# DSP (numpy, 44.1 kHz)
# =============================================================================================
def have_ffmpeg():
    return shutil.which("ffmpeg") is not None


def decode_raw(path):
    """mp3/wav -> float mono @ 44.1 kHz."""
    if have_ffmpeg():
        out = subprocess.run(
            ["ffmpeg", "-v", "error", "-i", str(path), "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"],
            check=True, capture_output=True).stdout
        return np.frombuffer(out, dtype=np.float32).astype(np.float64)
    if shutil.which("afconvert"):
        with tempfile.TemporaryDirectory() as td:
            o = Path(td) / "o.wav"
            subprocess.run(["afconvert", "-f", "WAVE", "-d", f"LEI16@{SR}", "-c", "1", str(path), str(o)],
                           check=True, capture_output=True)
            with wave.open(str(o), "rb") as w:
                raw = w.readframes(w.getnframes())
        return np.frombuffer(raw, dtype=np.int16).astype(np.float64) / 32768.0
    raise SystemExit("Install ffmpeg first:  brew install ffmpeg")


def _fft_filter(x, fn):
    spec = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(spec * fn(f), len(x))


def lowpass(x, fc):
    return _fft_filter(x, lambda f: 1.0 / (1.0 + (f / fc) ** 4))


def highpass(x, fc):
    return _fft_filter(x, lambda f: 1.0 - 1.0 / (1.0 + (f / fc) ** 4))


def bandpass(x, lo, hi):
    return highpass(lowpass(x, hi), lo)


def intensity(x):
    """How hard the performance hits: loudest 150 ms (peak-normalised) + brightness."""
    x = x / (np.max(np.abs(x)) + 1e-9)
    win = max(16, min(len(x), int(0.15 * SR)))
    c = np.convolve(x ** 2, np.ones(win) / win, "valid")
    i = int(np.argmax(c))
    seg = x[i:i + win]
    spec = np.abs(np.fft.rfft(seg * np.hanning(len(seg))))
    f = np.fft.rfftfreq(len(seg), 1 / SR)
    cent = float((spec * f).sum() / (spec.sum() + 1e-9))
    return 20 * np.log10(np.sqrt(c[i]) + 1e-9) + cent / 400.0


def ffmpeg_grade(src, cfg, quiet, kind="pick", echo=True):
    """Same character grade the ult screams use (formant/pitch drop, chest, presence, room)."""
    rate = cfg["rate"]
    tempo = max(0.5, min(2.0, cfg.get("speed", 1.0) / rate))
    ratio, makeup = KIND[kind].get("comp", (4.5, 5))
    af = ",".join([
        "silenceremove=start_periods=1:start_threshold=-45dB",
        f"aresample={SR}",
        f"asetrate={SR}*{rate:.4f}",
        f"aresample={SR}",
        f"atempo={tempo:.4f}",
        "highpass=f=70",
        f"equalizer=f=150:t=q:w=1.1:g={cfg['bass']:.1f}",
        "equalizer=f=2800:t=q:w=1.3:g=" + ("2.5" if quiet else "4.5"),
        f"acompressor=threshold=-16dB:ratio={ratio}:attack=3:release=50:makeup={makeup}",
        "apad=pad_dur=0.20",
    ] + ([f"aecho=0.85:0.80:{cfg['echo']}"] if echo else []) + [
        "alimiter=limit=0.96",
    ])
    out = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", str(src), "-af", af, "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"],
        check=True, capture_output=True).stdout
    return np.frombuffer(out, dtype=np.float32).astype(np.float64)


def numpy_grade(raw, cfg, quiet):
    """Fallback when ffmpeg is missing: resample pitch drop + chest/presence EQ."""
    x = raw
    idx = np.where(np.abs(x) > 0.01)[0]
    if len(idx):
        x = x[idx[0]:]
    n = int(len(x) / cfg["rate"])
    x = np.interp(np.linspace(0, len(x) - 1, n), np.arange(len(x)), x)
    bass = 10 ** (cfg["bass"] / 20.0) - 1.0
    x = x + 0.5 * bass * bandpass(x, 100, 260) + 0.35 * highpass(x, 2500)
    return np.tanh(x * 1.1)


def trim_tail(x, floor=0.012, pad=0.05):
    env = np.abs(x)
    k = max(1, int(0.01 * SR))
    env = np.convolve(env, np.ones(k) / k, "same")
    idx = np.where(env > floor * (np.max(env) + 1e-9))[0]
    if len(idx) == 0:
        return x
    return x[: min(len(x), idx[-1] + int(pad * SR))]


def squeeze_gaps(x, max_gap=0.12, thresh=0.015):
    """Attack/hurt shouts must be tight: crush internal dead air."""
    win = int(0.01 * SR)
    env = np.sqrt(np.convolve(x ** 2, np.ones(win) / win, "same"))
    quiet = env < thresh * (np.max(env) + 1e-9)
    out, i, n, keep = [], 0, len(x), int(max_gap * SR)
    while i < n:
        j = i
        while j < n and quiet[j] == quiet[i]:
            j += 1
        seg = x[i:j]
        if quiet[i] and len(seg) > keep:
            h = keep // 2
            seg = np.concatenate([seg[:h] * np.linspace(1, 0, h), seg[-(keep - h):] * np.linspace(0, 1, keep - h)])
        out.append(seg)
        i = j
    return np.concatenate(out)


def tighten_pauses(x, keep=0.035, min_gap=0.065, rel_db=-26.0):
    """Remove the pauses BETWEEN the words of a name ("MIYAMOTO... MUSASHI").  Run on the DRY signal (before the echo).
    Fricatives (the "sh" / "s" at the end of Musashi / Zeus / Anubis) are protected: a stretch only counts as a pause
    when both the full-band AND the high-band envelope are quiet.  The first and last stretch are never touched."""
    win = max(8, int(0.008 * SR))
    ker = np.ones(win) / win
    env = np.sqrt(np.convolve(x ** 2, ker, "same"))
    hf = np.sqrt(np.convolve(highpass(x, 3500) ** 2, ker, "same")) * 1.8
    ref = float(np.max(env)) + 1e-9
    thr = ref * 10 ** (rel_db / 20.0)
    speech = (env > thr) | (hf > thr)
    idx = np.where(speech)[0]
    if len(idx) == 0:
        return x
    first, last = int(idx[0]), int(idx[-1])
    out, i, n = [x[:first]], first, last + 1
    kp, mg = int(keep * SR), int(min_gap * SR)
    while i < n:
        j = i
        while j < n and speech[j] == speech[i]:
            j += 1
        seg = x[i:j]
        if (not speech[i]) and len(seg) > mg:
            h = kp // 2
            seg = np.concatenate([seg[:h] * np.linspace(1, 0, h), seg[-(kp - h):] * np.linspace(0, 1, kp - h)])
        out.append(seg)
        i = j
    out.append(x[n:])
    return np.concatenate(out)


def apply_echo(x, spec, tail_s=0.45):
    """Same room as ffmpeg's aecho ('d1|d2|d3:g1|g2|g3'), done in numpy so it can run AFTER the pauses are removed."""
    delays, _, gains = spec.partition(":")
    ds = [float(d) / 1000.0 for d in delays.split("|")]
    gs = [float(g) for g in gains.split("|")]
    y = np.concatenate([x, np.zeros(int(tail_s * SR))])
    out = y.copy()
    for d, g in zip(ds, gs):
        k = int(d * SR)
        out[k:] += g * y[: len(y) - k]
    return out * 0.85


def thump(f_hi, dur=0.16):
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = (f_hi * 0.5) + (f_hi * 0.5) * np.exp(-t / (dur * 0.25))
    ph = 2 * np.pi * np.cumsum(f) / SR
    env = np.exp(-t / (dur * 0.32))
    a = max(1, int(0.002 * SR))
    env[:a] *= np.linspace(0, 1, a)
    return np.sin(ph) * env


def breath_snap(dur=0.05, decay=0.014, seed=7):
    n = int(dur * SR)
    z = bandpass(np.random.default_rng(seed).standard_normal(n), 1800, 9000)
    z *= np.exp(-np.arange(n) / SR / decay)
    return z / (np.max(np.abs(z)) + 1e-9)


def cfg_for(cid, kind):
    if kind == "ko_call":
        return dict(ANNOUNCER, echo=KO_ECHO, body=44)
    return ANNOUNCER if kind == "announcer" else CAST[cid]


def old_scream_layer(cid):
    """The old shared scream from assets/audio/sfx (what you liked), pitched toward this champion's voice."""
    gods = {"zeus", "anubis", "thor", "susanoo"}
    f = SFX_DIR / ("voice_ult_god.wav" if cid in gods else "voice_ult_mortal.wav")
    if not f.exists():
        return None
    try:
        y = decode_raw(f)
    except Exception:
        return None
    r = CAST[cid]["rate"]  # <1 = deeper, like the champion's own grade
    y = np.interp(np.arange(0, len(y) - 1, r), np.arange(len(y)), y)
    y = bandpass(y, 110, 7000)
    return y / (np.max(np.abs(y)) + 1e-9)


def impact_master(x, cid, kind):
    k = KIND[kind]
    quiet = cid in QUIET and kind != "announcer"
    s = 0.2 if quiet else 1.0
    x = x / (np.max(np.abs(x)) + 1e-9)

    # tight cut for attacks / hurts / announcer (no dead air = no "slow" feeling)
    if kind in TIGHT:
        x = squeeze_gaps(x)
    elif k.get("squeeze"):
        x = squeeze_gaps(x, max_gap=k["squeeze"], thresh=0.03)
    # V15: kinds with tail=True keep the natural end of the word (low trim floor + generous pad) and the length cap
    # is only a safety net; the old 0.012 floor / short pad chopped the last syllable ("Musashi" -> "Musha-").
    x = trim_tail(x, 0.004, 0.14) if k.get("tail") else trim_tail(x)
    x = x[: int(k["maxlen"] * SR)]

    on = np.where(np.abs(x) > 0.12)[0]
    onset = int(on[0]) if len(on) else 0

    # 1) hard transient: the first ~35 ms punch through the mix
    if k["trans"] > 1.0 and not quiet:
        t = np.arange(len(x) - onset) / SR
        gain = np.ones(len(x))
        gain[onset:] = 1.0 + (k["trans"] - 1.0) * np.exp(-t / 0.035)
        x = x * gain

    # 2) parallel saturation: grit + perceived loudness
    g = k["punch"] * 0.5 * s
    if g > 0:
        x = x * (1 - g) + (np.tanh(3.2 * x) / np.tanh(3.2)) * g

    # 3) chest thump + breath snap, aligned to the onset
    layers = np.zeros(len(x) + int(0.3 * SR))
    # 3b) screams: layer the old scream underneath for body and impact
    if k.get("scream") and not quiet and ULT_LAYER_DB is not None:
        sc = old_scream_layer(cid)
        if sc is not None:
            sc = sc * 10 ** (-ULT_LAYER_DB / 20.0)
            st = max(0, onset - int(0.02 * SR))
            n = min(len(sc), len(layers) - st)
            if n > 0:
                sc = sc[:n].copy()
                r = min(n, int(0.25 * SR))
                sc[-r:] *= np.linspace(1, 0, r)
                layers[st:st + n] += sc
    if k["thump"] > 0 and not quiet:
        th = thump(cfg_for(cid, kind)["body"]) * k["thump"]
        layers[onset:onset + len(th)] += th[: len(layers) - onset]
    if k["breath"] > 0 and not quiet:
        bs = breath_snap() * k["breath"]
        layers[onset:onset + len(bs)] += bs[: len(layers) - onset]
    pad = np.zeros(len(layers))
    pad[: len(x)] = x
    x = pad + layers
    x = trim_tail(x, 0.004, 0.14) if k.get("tail") else trim_tail(x, 0.01, 0.03)

    # 4) soft limiter, fades, level
    if "target_rms" not in k:
        x = np.tanh(x * 1.15) / np.tanh(1.15)
    a, r = int(0.002 * SR), int((0.03 if kind in TIGHT else (0.16 if k.get("tail") else 0.08)) * SR)
    x[:a] *= np.linspace(0, 1, a)
    r = min(r, len(x))
    x[-r:] *= np.linspace(1, 0, r)
    peak = k["peak"] * (0.55 if (quiet and "target_rms" not in k) else 1.0)
    if "target_rms" in k:
        # loudness-targeted (announcer): set the RMS of the voiced part, then soft-limit under the peak cap
        voiced = np.abs(x) > 0.02 * (np.max(np.abs(x)) + 1e-9)
        rms = np.sqrt(np.mean(x[voiced] ** 2)) + 1e-9
        x = x * (10 ** (k["target_rms"] / 20.0) / rms)
        x = peak * np.tanh(x / peak)
        return x
    return x / (np.max(np.abs(x)) + 1e-9) * peak


def save_wav(path, x):
    path.parent.mkdir(parents=True, exist_ok=True)
    pcm = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


# =============================================================================================
# Orchestration
# =============================================================================================
def line_text(cid, kind):
    if kind == "ko_call":
        return KO_CALL.get(cid, "")
    if kind == "announcer":
        return (ANN_TAGS_KEEP if cid in ANN_KEEP else ANN_TAGS) + ANN_LINES.get(cid, "")
    return LINES.get(cid, {}).get(kind, "")


def cache_path(cid, kind, take):
    """Cache key includes voice id + line text, so recasting or rewriting a line never reuses old takes."""
    key = zlib.crc32((cfg_for(cid, kind)["voice"] + "|" + line_text(cid, kind)).encode()) & 0xFFFFFF
    return CACHE_DIR / f"{cid}_{kind}_{key:06x}_t{take}.mp3"


def build_jobs(champs, kinds):
    jobs = []
    for cid in champs:
        for kind in kinds:
            if kind == "ko_call":
                if cid in KO_CALL:
                    jobs.append((cid, kind, KO_CALL[cid], KIND[kind]["takes"]))
                continue
            if kind == "announcer":
                if cid in ANN_LINES:
                    jobs.append((cid, kind, line_text(cid, kind), KIND[kind]["takes"]))
                continue
            text = LINES.get(cid, {}).get(kind)
            if text and cid in CAST:
                jobs.append((cid, kind, text, KIND[kind]["takes"]))
    return jobs


def out_path(cid, kind):
    if kind == "ko_call":
        return ANN_DIR / "announcer_ko.wav"
    if kind == "announcer":
        return ANN_DIR / f"announcer_{cid}.wav"
    return VOICE_DIR / f"{cid}_{kind}.wav"


def master_job(cid, kind, takes_n, quiet_msg=True):
    files = [cache_path(cid, kind, t) for t in range(takes_n) if cache_path(cid, kind, t).exists()]
    if not files:
        return None
    best = files[0]
    if len(files) > 1 and kind in SCORED:
        scores = []
        for f in files:
            try:
                scores.append((intensity(decode_raw(f)), f))
            except Exception:
                pass
        if scores:
            best = max(scores, key=lambda s: s[0])[1]
    quiet = cid in QUIET and kind != "announcer"
    cfg = cfg_for(cid, kind)
    tighten = bool(KIND[kind].get("tighten"))
    if have_ffmpeg():
        x = ffmpeg_grade(best, cfg, quiet, kind, echo=not tighten)
    else:
        x = numpy_grade(decode_raw(best), cfg, quiet)
        tighten = tighten and False
    if tighten:
        x = apply_echo(tighten_pauses(x), cfg["echo"])
    x = impact_master(x, cid, kind)
    out = out_path(cid, kind)
    save_wav(out, x)
    return out, len(x) / SR, best.name


def main():
    ap = argparse.ArgumentParser(description="Gunarok voice director (ElevenLabs).")
    ap.add_argument("--only", help="comma list of champion ids")
    ap.add_argument("--kinds", help="comma list of kinds (default: pick,win,ult,clash,announcer)")
    ap.add_argument("--takes", type=int, help="override takes per energetic line (default 2)")
    ap.add_argument("--remaster", action="store_true", help="no API: re-master cached takes only")
    ap.add_argument("--dry-run", action="store_true", help="print lines + credit estimate, call nothing")
    ap.add_argument("--list-voices", action="store_true")
    ap.add_argument("--recast", help="id=VOICE_ID[,id=VOICE_ID]")
    ap.add_argument("--model", choices=["v3", "v2"], default="v3")
    ap.add_argument("--ult-layer-db", type=float, help="old scream under ult/clash, dB below the voice (default 9; lower = louder)")
    ap.add_argument("--no-ult-layer", action="store_true", help="ult/clash without the old scream underneath")
    ap.add_argument("--say", action="append", metavar='ID=TEXT',
                    help='try another spelling for a name the announcer mispronounces, e.g. --say "simo_hayha=SEE-mo HAY-ha-ha" '
                         '(each spelling is cached separately, so switching back costs nothing)')
    ap.add_argument("--force", action="store_true", help="regenerate even if cached; ignore credit guard")
    args = ap.parse_args()

    global ULT_LAYER_DB
    if args.no_ult_layer:
        ULT_LAYER_DB = None
    elif args.ult_layer_db is not None:
        ULT_LAYER_DB = args.ult_layer_db
    for pair in args.say or []:
        cid, _, text = pair.partition("=")
        cid, text = cid.strip(), text.strip()
        if cid not in ANN_LINES or not text:
            raise SystemExit(f"--say: unknown champion or empty text in '{pair}'")
        ANN_LINES[cid] = text
    api_key = os.environ.get("ELEVENLABS_API_KEY", "").strip()
    if args.list_voices:
        if not api_key:
            raise SystemExit("Set ELEVENLABS_API_KEY first.")
        list_voices(api_key)
        return

    if args.recast:
        for pair in args.recast.split(","):
            cid, _, vid = pair.partition("=")
            cid, vid = cid.strip(), vid.strip()
            if not vid or (cid not in CAST and cid != "announcer"):
                raise SystemExit(f"--recast: unknown champion or empty id in '{pair}'")
            (ANNOUNCER if cid == "announcer" else CAST[cid])["voice"] = vid

    everyone = list(CAST) + [c for c in ANN_LINES if c not in CAST] + list(KO_CALL)
    champs = [c.strip() for c in args.only.split(",")] if args.only else everyone
    for c in champs:
        if c not in everyone:
            raise SystemExit(f"Unknown champion '{c}'. Options: {', '.join(everyone)}")
    kinds = [k.strip() for k in args.kinds.split(",")] if args.kinds else list(DEFAULT_KINDS)
    for k in kinds:
        if k not in KIND:
            raise SystemExit(f"Unknown kind '{k}'. Options: {', '.join(KIND)}")
    if args.takes:
        for k in KIND.values():
            if k["takes"] > 1:
                k["takes"] = max(1, args.takes)

    jobs = build_jobs(champs, kinds)
    todo_chars = 0
    for cid, kind, text, n in jobs:
        for t in range(n):
            if args.force or not cache_path(cid, kind, t).exists():
                todo_chars += len(text)

    if args.dry_run:
        for cid, kind, text, n in jobs:
            print(f"  {cid:15s} {kind:11s} x{n}  {text}")
        print(f"\n{len(jobs)} lines, about {todo_chars} credits for takes not yet cached.")
        return

    CACHE_DIR.mkdir(parents=True, exist_ok=True)
    if not args.remaster:
        if not api_key:
            raise SystemExit("Set ELEVENLABS_API_KEY first (export ELEVENLABS_API_KEY='sk_...').")
        quota = get_quota(api_key)
        if quota is not None:
            remaining, limit = quota
            print(f"Credits: {remaining} of {limit} left, this run needs about {todo_chars}.")
            if todo_chars > remaining and not args.force:
                for k in KIND.values():
                    k["takes"] = 1
                jobs = build_jobs(champs, kinds)
                todo_chars = sum(len(t) for c, k, t, n in jobs
                                 if args.force or not cache_path(c, k, 0).exists())
                print(f"Not enough for 2 takes, dropping to 1 take (about {todo_chars}).")
                if todo_chars > remaining:
                    raise SystemExit("Still not enough credits. Use --only / --kinds to do part of it, "
                                     "or --force to try anyway.")
        client = Client(api_key, force_v2=(args.model == "v2"))
        print(f"Directing {len(jobs)} lines...")
        for cid, kind, text, n in jobs:
            for t in range(n):
                p = cache_path(cid, kind, t)
                if p.exists() and not args.force:
                    continue
                seed = (zlib.crc32(f"{cid}_{kind}".encode()) % 100000) + t * 7919
                try:
                    data, model = client.tts(cfg_for(cid, kind)["voice"], text, kind, seed)
                except ApiError as e:
                    print(f"  FAILED {cid}_{kind} take {t + 1}: {e}")
                    continue
                p.write_bytes(data)
                print(f"  take  {cid + '_' + kind:28s} t{t + 1}  [{model.replace('eleven_', '')}]  {strip_tags(text)}")
                time.sleep(0.25)

    print("Mastering...")
    done = missing = 0
    for cid, kind, text, n in jobs:
        res = master_job(cid, kind, n)
        if res is None:
            missing += 1
            print(f"  skip  {cid}_{kind} (no raw take, run without --remaster)")
            continue
        out, dur, src = res
        done += 1
        print(f"  wrote {str(out.relative_to(ROOT)):46s} {dur:4.2f}s  <- {src}")
    print(f"\nDone: {done} voice files written" + (f", {missing} skipped" if missing else "")
          + ". Launch Godot (F5).")


if __name__ == "__main__":
    main()
