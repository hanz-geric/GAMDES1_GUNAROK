"""Per-champion voice casting for Gunarok.

Each champion gets their OWN voice actor (a distinct neural voice / language), their own
lines, and their own scream style for the Ultimate.  Used by:
  tools/fetch_voice_lines.py   (downloads the raw TTS lines - needs network)
  tools/generate_voices.py     (builds the final game-ready WAVs - offline)

Kinds:  pick  ult  light1 light2  heavy1 heavy2  win  ko
        (hurt_light / hurt_heavy are always synthesised by the vocal-tract synth)
A kind set to None means "no TTS for this clip" (the synth or silence is used instead).
"""

# voice: edge-tts voice name, pitch: Hz offset, rate: %, vol: %
CAST = {
    "zeus": {
        "voice": "en-GB-RyanNeural", "pitch": -22, "rate": -6,
        "lines": {
            "pick": "I am Zeus. King of the gods.",
            "ult": "Behold! The wrath of Olympus!",
            "light1": "Hah!", "light2": "Hmph!",
            "heavy1": "Haaah!", "heavy2": "Begone!",
            "win": "Kneel before the sky.",
            "ko": "Impossible.",
        },
    },
    "anubis": {
        "voice": "en-US-GuyNeural", "pitch": -32, "rate": -14,
        "lines": {
            "pick": "Your heart will be weighed.",
            "ult": "Face the judgment of the dead!",
            "light1": "Hah.", "light2": "Hmph.",
            "heavy1": "Begone!", "heavy2": "Perish!",
            "win": "The scales have spoken.",
            "ko": "Even gods must rest.",
        },
    },
    "thor": {
        "voice": "en-US-ChristopherNeural", "pitch": -14, "rate": 0,
        "lines": {
            "pick": "Who dares challenge the god of thunder?",
            "ult": "For Asgard! Thunder, answer me!",
            "light1": "Hah!", "light2": "Hyah!",
            "heavy1": "Haaargh!", "heavy2": "Take this!",
            "win": "Hahaha! A worthy foe!",
            "ko": "Odin, forgive me.",
        },
    },
    "ragnar": {
        "voice": "en-IE-ConnorNeural", "pitch": -8, "rate": 0,
        "lines": {
            "pick": "Odin, watch me fight!",
            "ult": "Aaargh! To Valhalla!",
            "light1": "Hah!", "light2": "Hyah!",
            "heavy1": "Raaargh!", "heavy2": "For Odin!",
            "win": "Skoal! Tonight we feast!",
            "ko": "Valhalla awaits.",
        },
    },
    "leonidas": {
        "voice": "en-AU-WilliamMultilingualNeural", "pitch": -10, "rate": -4,
        "lines": {
            "pick": "Spartans, ready your spears!",
            "ult": "Spartans! Hold the line!",
            "light1": "Hah!", "light2": "Hup!",
            "heavy1": "Hoo-ah!", "heavy2": "Spartans!",
            "win": "Return with your shield, or on it.",
            "ko": "Sparta lives.",
        },
    },
    "susanoo": {
        "voice": "ja-JP-KeitaNeural", "pitch": -34, "rate": -8,
        "lines": {
            "pick": "素戔嗚尊、参る！",
            "ult": "嵐よ、荒れ狂え！天叢雲剣！",
            "light1": "はっ！", "light2": "せい！",
            "heavy1": "うおおお！", "heavy2": "はあっ！",
            "win": "我が嵐を見たか！",
            "ko": "無念。",
        },
    },
    "musashi": {
        "voice": "ja-JP-KeitaNeural", "pitch": 4, "rate": 0,
        "lines": {
            "pick": "二天一流、宮本武蔵。参る。",
            "ult": "二天一流！奥義、二天一閃！",
            "light1": "はっ！", "light2": "ふん！",
            "heavy1": "せいやあ！", "heavy2": "きえええ！",
            "win": "剣の道に、終わりはない。",
            "ko": "見事。",
        },
    },
    "simo_hayha": {
        # Nonchalant, cold, quiet: barely speaks.  Finnish, deadpan.
        "voice": "fi-FI-HarriNeural", "pitch": -26, "rate": -18,
        "lines": {
            "pick": "Valmis.",
            "ult": "Yksi laukaus.",
            "light1": None, "light2": None,
            "heavy1": "Hm.", "heavy2": None,
            "win": "Hyvä.",
            "ko": "Perkele.",
        },
    },
    "julius_caesar": {
        "voice": "it-IT-GiuseppeMultilingualNeural", "pitch": -6, "rate": 0,
        "lines": {
            "pick": "Veni. Vidi. Vici.",
            "ult": "Charge, my soldiers! For Rome!",
            "light1": "Hah!", "light2": "Hup!",
            "heavy1": "Avanti!", "heavy2": "Roma!",
            "win": "Veni, vidi, vici!",
            "ko": "Et tu?",
        },
    },
    "crazy_horse": {
        "voice": "en-US-RogerNeural", "pitch": -6, "rate": 0,
        "lines": {
            "pick": "Today is a good day to fight.",
            "ult": "Hoka hey! Today is a good day to die!",
            "light1": "Hah!", "light2": "Hiyah!",
            "heavy1": "Hoka hey!", "heavy2": "Hiyah!",
            "win": "The spirits ride with me.",
            "ko": "My spirit rides on.",
        },
    },
    "lapu_lapu": {
        "voice": "fil-PH-AngeloNeural", "pitch": -4, "rate": 0,
        "lines": {
            "pick": "Ako si Lapulapu, hari ng Mactan!",
            "ult": "Walang aatras! Para sa Mactan!",
            "light1": "Hah!", "light2": "Hiya!",
            "heavy1": "Haaay!", "heavy2": "Sige!",
            "win": "Malaya ang Mactan!",
            "ko": "Mactan.",
        },
    },
    "nai_khanom_tom": {
        # Ultimate + attack shouts are Bruce-Lee style kiai made by the synth; speech lines are Thai.
        "voice": "th-TH-NiwatNeural", "pitch": 4, "rate": 4,
        "lines": {
            "pick": "สวัสดีครับ ผมนายขนมต้ม นักมวยไทย",
            "ult": None,
            "light1": None, "light2": None,
            "heavy1": None, "heavy2": None,
            "win": "มวยไทยไม่แพ้ใคร!",
            "ko": None,
        },
    },
}

# TTS delivery per kind: extra pitch Hz, rate %, volume %
KIND_STYLE = {
    "pick": (0, 0, 0),
    "ult": (6, 4, 60),
    "light1": (8, 14, 40),
    "light2": (8, 14, 40),
    "heavy1": (4, 0, 60),
    "heavy2": (4, 0, 60),
    "win": (2, -2, 25),
    "ko": (-6, -18, 0),
}
