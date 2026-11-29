import os
import re
import shutil

# Portable Gunarok Teammate Dynamic Sprite Generator
# Run via Antigravity `run_workflow` from repo root (GAMDES1_GUNAROK):
#   Stage 1 (16 sheets): Dynamic Moving-Ultimate animations (ultimate_1 & ultimate_2)
#                        for the 8 champions NOT in the Phase-1 fix queue.
#   Stage 2 (60 sheets): Dynamic Directional Attack animations (forward/back/jump light & heavy)
#                        for the 10 remaining champions (Leonidas already done).
#
# ZERO overlap with Phase-1 hallucination fixes (lapulapu/grabbed, zeus 3, leonidas 3,
# caesar/seize_throw, ragnar/skill_low, musashi 14) so both teammates can work in parallel!

ROOT = os.getcwd()
REF_DIR = os.path.join(ROOT, "art_source", "sprites", "references")
SHEET_DIR = os.path.join(ROOT, "art_source", "sprites", "sheets")
DONE_FILE = os.path.join(ROOT, "tools", "teammate_handoff", "done.txt")

os.makedirs(os.path.dirname(DONE_FILE), exist_ok=True)
DONE = set()
if os.path.exists(DONE_FILE):
    with open(DONE_FILE, "r", encoding="utf-8") as f:
        DONE = set(line.strip() for line in f if line.strip())

def mark_done(key):
    DONE.add(key)
    with open(DONE_FILE, "a", encoding="utf-8") as f:
        f.write(key + "\n")

CHAMPIONS = {
    "leonidas": {
        "bg": "Plain flat solid light gray background (#C9C9C9)",
        "desc": "Leonidas, Spartan king: bronze Corinthian helmet with red crest, red cloak, bare muscular torso, dark leather skirt, sandals with leg wraps, bronze round shield with lambda emblem on his left arm, wooden spear with bronze tip in his right hand. BOTH shield AND full-length spear MUST stay visible and consistent in EVERY frame.",
        "ult_1": ("ultimate_1", 4, "2x2", "4:3", "a 2 by 2 grid of exactly 4 frames, 2 frames in the top row and 2 in the bottom row, read left to right then top to bottom", True,
                  "Moving Ultimate Part 1 (Phalanx Charge Rush): crouching low behind his bronze lambda shield, exploding into a blazing forward armored sprint charge with spear leveled forward, red cloak streaming behind, launching off his front foot into a leap."),
        "ult_2": ("ultimate_2", 4, "2x2", "4:3", "a 2 by 2 grid of exactly 4 frames, 2 frames in the top row and 2 in the bottom row, read left to right then top to bottom", False,
                  "Moving Ultimate Part 2 (Leaping Spartan Spear Meteor Slam): soaring high mid-air raising his bronze spear overhead with golden energy glint, plunging diagonally downward spear-first, slamming down into a heroic kneeling impact pose with shield braced."),
        "moves": {
            "forward_light": "Advancing Spear Thrust: stepping sharply forward into a lunging mid-height straight spear poke past the shield, crisp subtle glint, then recovering.",
            "back_light": "Backstep Shield Check: leaning/stepping slightly back while jabbing the spear forward to keep an enemy at bay, shield braced.",
            "jump_light": "Mid-Air Spear Jab: airborne with knees tucked, snapping a quick downward-angled spear jab forward, then pulling back in air.",
            "forward_heavy": "Charging Phalanx Drive: deep forward charge lunge driving the bronze shield and spear forward together in a powerful strike, cloak billowing, then recovering.",
            "back_heavy": "Rising Spartan Anti-Air: planting back foot and thrusting the spear steeply upward at a 45-degree angle into the air above him to swat a jumping enemy, then recovering.",
            "jump_heavy": "Diving Spear Slam: mid-air raising the spear high overhead, then slamming it heavily downward-forward in a steep diagonal strike while airborne.",
        },
    },
    "caesar": {
        "bg": "Plain flat solid light gray background (#C9C9C9)",
        "desc": "Julius Caesar, Roman general: golden laurel wreath on short dark brown hair, clean-shaven, crimson tunic under a bronze muscled cuirass with gold trim, purple general's cloak, leather strip skirt, strapped sandals, a Roman gladius short sword in his right hand, NO shield. Gladius sword MUST stay full-sized in his right hand in EVERY frame.",
        "ult_1": ("ultimate_1", 4, "2x2", "4:3", "a 2 by 2 grid of exactly 4 frames, 2 frames in the top row and 2 in the bottom row, read left to right then top to bottom", True,
                  "Moving Ultimate Part 1 (Imperial Command & Surge): raising his gladius high summoning Rome with purple cloak billowing, striding sharply forward commanding the charge, springing forward into an agile imperial forward leap."),
        "ult_2": ("ultimate_2", 4, "2x2", "4:3", "a 2 by 2 grid of exactly 4 frames, 2 frames in the top row and 2 in the bottom row, read left to right then top to bottom", True,
                  "Moving Ultimate Part 2 (Finishing Gladius Lunge): landing from his leap into a blistering forward lunge, unleashing a massive wide crimson-gold gladius cleave arc, finishing in a commanding Roman conqueror stance."),
        "moves": {
            "forward_light": "Advancing Gladius Stab: stepping forward quickly into a crisp horizontal Roman gladius thrust at chest height, cape trailing, then recovering.",
            "back_light": "Backstep Pommel Check: shifting weight backward onto the back foot while snapping a quick horizontal defensive gladius slash to create space.",
            "jump_light": "Mid-Air Gladius Flick: airborne with knees bent, flicking a fast downward-forward slash with his gladius, then retracting in mid-air.",
            "forward_heavy": "Imperial Lunging Cleave: deep lunging forward step swinging the gladius in a heavy wide diagonal slash with crisp white slash arc, cape flaring, then recovering.",
            "back_heavy": "Rising Aquila Uppercut: leaning slightly back and sweeping the gladius in a strong upward rising slash aimed high diagonally into the air (anti-air), then recovering.",
            "jump_heavy": "Diving Gladius Smash: mid-air raising the gladius with both hands overhead, then bringing it crashing downward-forward in a heavy air chop.",
        },
    },
    "ragnar": {
        "bg": "Plain flat solid light gray background (#C9C9C9)",
        "desc": "Ragnar, Viking warrior: round iron Viking helmet with nose guard (NO horns), long braided brown hair and thick brown beard, dark olive-green wool tunic, brown leather belt and arm wraps, brown trousers with leg wraps, holding a LARGE bearded battle axe in EVERY frame (must NEVER disappear or shrink into a tiny axe).",
        "ult_1": ("ultimate_1", 4, "2x2", "4:3", "a 2 by 2 grid of exactly 4 frames, 2 frames in the top row and 2 in the bottom row, read left to right then top to bottom", False,
                  "Moving Ultimate Part 1 (Valhalla Berserker Leap): roaring as he vaults high into the air, whipping his large bearded battle axe in fierce airborne slashing motions mid-leap with braids flying."),
        "ult_2": ("ultimate_2", 4, "2x2", "4:3", "a 2 by 2 grid of exactly 4 frames, 2 frames in the top row and 2 in the bottom row, read left to right then top to bottom", False,
                  "Moving Ultimate Part 2 (Bifrost Meteor Axe Slam): at the peak of his jump gripping the large battle axe overhead with both hands, plunging steeply downward axe-first, crashing down into a fierce ground-splitting slam."),
        "moves": {
            "forward_light": "Advancing Haft Strike: stepping sharply forward driving the bearded battle axe shaft/butt forward in a quick mid thrust, then recovering.",
            "back_light": "Backstep Axe Check: shifting backward while whipping a fast defensive horizontal swipe with the large bearded battle axe.",
            "jump_light": "Mid-Air Axe Swipe: airborne with knees tucked, swinging a fast forward-downward swipe with his large battle axe, then recovering in air.",
            "forward_heavy": "Berserker Lunging Chop: deep charging step forward swinging the large bearded battle axe in a massive heavy forward overhead cleave, then recovering.",
            "back_heavy": "Rising Viking Anti-Air: planting back foot and swinging the large bearded battle axe upward in a steep rising diagonal uppercut arc into the air, then recovering.",
            "jump_heavy": "Diving Axe Slam: mid-air lifting the large bearded battle axe high overhead with both hands, then slamming it violently downward-forward.",
        },
    },
    "musashi": {
        "bg": "Plain flat solid light gray background (#C9C9C9)",
        "desc": "Miyamoto Musashi, Japanese swordsman: black hair tied in a topknot, stern face, dark navy kimono with gray hakama trousers, straw sandals, holding TWO drawn swords in EVERY SINGLE FRAME: a long katana in his right hand AND a clearly visible medium-length wakizashi sword (NOT a tiny dagger/knife, NEVER disappearing!) in his left hand.",
        "moves": {
            "forward_light": "Advancing Dual Thrust: stepping swiftly forward thrusting his long katana straight ahead at chest height while holding his full wakizashi ready in his left hand, then recovering.",
            "back_light": "Backstep Twin Check: stepping back slightly while flicking a crisp defensive diagonal slash with his katana and guarding with his clearly visible wakizashi.",
            "jump_light": "Mid-Air Katana Flick: airborne with knees tucked, snapping a fast downward katana slash forward while holding his wakizashi clearly visible in his left hand.",
            "forward_heavy": "Lunging Niten Double-Slash: deep lunging forward step swinging BOTH the long katana and the medium wakizashi in a powerful forward scissor cleave, then recovering.",
            "back_heavy": "Rising Swallow Anti-Air: leaning back on the rear foot and sweeping BOTH swords sharply upward diagonally into the air (anti-air slash), both blades clearly visible, then recovering.",
            "jump_heavy": "Diving Dual-Blade Smash: mid-air raising both katana and wakizashi high overhead, then crashing both blades heavily downward-forward.",
        },
    },
    "lapulapu": {
        "bg": "Plain flat solid light gray background (#C9C9C9)",
        "desc": "Lapu-Lapu, Visayan chieftain of Mactan: brown skin, long black hair under a red putong head wrap, bare muscular chest and arms with traditional Visayan tattoo patterns, red bahag loincloth, gold armbands and earrings, barefoot, holding ONE clean straight-edged steel Filipino kampilan sword with a SINGLE sharp pointed tip (NO forked/split tip!) in his right hand AND a carved dark-brown wooden rectangular Visayan kalasag shield strapped to his left arm in EVERY frame.",
        "moves": {
            "forward_light": "Advancing Kampilan Thrust: stepping rapidly forward behind his wooden kalasag shield driving the clean kampilan in a crisp straight mid thrust, then recovering.",
            "back_light": "Backstep Shield Check: shifting backward raising his carved wooden kalasag shield while snapping a fast defensive backhand slash with the kampilan sword.",
            "jump_light": "Mid-Air Kampilan Slash: airborne with knees tucked, guarding with his wooden kalasag shield and whipping a fast downward-forward slash with the kampilan.",
            "forward_heavy": "Mactan Kalasag Ram & Cleave: deep charging forward lunge bashing with his wooden kalasag shield and unleashing a heavy wide chop with his clean kampilan, then recovering.",
            "back_heavy": "Rising Tide Anti-Air: planting the back foot with kalasag shield braced and sweeping the clean kampilan sharply upward diagonally into the sky, then recovering.",
            "jump_heavy": "Diving Kampilan Crash: mid-air raising the clean kampilan high overhead while bracing the wooden kalasag shield, crashing heavily downward-forward.",
        },
    },
    "simo": {
        "bg": "Plain flat solid dark green background (#1E5A32)",
        "desc": "Simo Hayha, Finnish sniper: short and stocky, white snow-camouflage smock and trousers, white winter cap with ear flaps, WEARING A WHITE WINTER SNOW CLOTH FACE MASK covering his nose and mouth (only fierce eyes visible!), brown leather boots and belt, holding a full-length wooden bolt-action rifle with iron sights (NO scope) in EVERY frame.",
        "ult_1": ("ultimate_1", 4, "2x2", "4:3", "a 2 by 2 grid of exactly 4 frames, 2 frames in the top row and 2 in the bottom row, read left to right then top to bottom", False,
                  "Moving Ultimate Part 1 (Arctic Tactical Evade Leap): vaulting cleanly backward upright through the air while keeping his iron-sight bolt-action rifle aimed dead-steady forward to create sniper distance (NO upside-down flip, stay upright and tactical!)."),
        "ult_2": ("ultimate_2", 4, "2x2", "4:3", "a 2 by 2 grid of exactly 4 frames, 2 frames in the top row and 2 in the bottom row, read left to right then top to bottom", True,
                  "Moving Ultimate Part 2 (White Death Recoil Kill-Shot): landing smoothly in a braced sniper kneeling stance, sighting down the iron sights, firing a massive blinding muzzle blast with fierce backward recoil slide, then calmly cycling the bolt."),
        "moves": {
            "forward_light": "Advancing Rifle Jab: stepping briskly forward thrusting the rifle muzzle straight forward in a quick mid bayonet-style poke, then recovering.",
            "back_light": "Backstep Butt-Stock Check: shifting backward onto the rear boot while snapping the wooden rifle stock/muzzle defensively forward.",
            "jump_light": "Mid-Air Rifle Snap: airborne with knees tucked, snapping a quick angled hip-shot/muzzle strike forward-downward (small muzzle flash only, no floating bullet), then recovering.",
            "forward_heavy": "Charging Rifle Slam: deep lunging step forward swinging the full-length rifle heavily forward in a powerful butt-stock bash / point-blank blast, then recovering.",
            "back_heavy": "Rising Anti-Air Shot: bracing on the back foot and aiming the bolt-action rifle steeply upward at a 45-degree diagonal into the air firing a crisp upward shot (small muzzle flash only, no projectile), then recovering.",
            "jump_heavy": "Diving Rifle Butt-Smash: mid-air raising the rifle overhead and slamming it heavily downward-forward as he descends.",
        },
    },
    "naikhanomtom": {
        "bg": "Plain flat solid light gray background (#C9C9C9)",
        "desc": "Nai Khanom Tom, Thai Muay Boran fighter: lean muscular build, tan skin, short black hair with a white-and-red mongkhon headband, bare chest, red shorts with a cloth sash, red prajioud armbands, hands and forearms wrapped in hemp rope, barefoot, COMPLETELY UNARMED (NO weapons ever).",
        "ult_1": ("ultimate_1", 4, "2x2", "4:3", "a 2 by 2 grid of exactly 4 frames, 2 frames in the top row and 2 in the bottom row, read left to right then top to bottom", True,
                  "Moving Ultimate Part 1 (Ten Champions Blitz Rush): exploding forward in a blistering Muay Boran advancing rush — lunging straight punch, slashing forward elbow, spinning roundhouse step-in, coiling low to launch."),
        "ult_2": ("ultimate_2", 4, "2x2", "4:3", "a 2 by 2 grid of exactly 4 frames, 2 frames in the top row and 2 in the bottom row, read left to right then top to bottom", False,
                  "Moving Ultimate Part 2 (Soaring Flying Tiger-Knee): launching explosively high into the air driving a devastating golden-aura Flying Muay Boran Tiger-Knee forward, extending at peak altitude, then descending cleanly into fighting guard."),
        "moves": {
            "forward_light": "Advancing Muay Step-Elbow: stepping sharply forward driving a fast horizontal slashing lead elbow strike at chest/chin height, then recovering.",
            "back_light": "Backstep Check-Jab: leaning back on the rear foot while snapping a quick long defensive lead straight punch to keep distance.",
            "jump_light": "Mid-Air Jumping Knee: airborne driving a sharp fast lead knee forward-downward while keeping fists guarded, then retracting.",
            "forward_heavy": "Charging Superman Punch: lunging sharply forward in an explosive Muay Boran leaping straight right cross punch, back leg kicking back for power, then recovering.",
            "back_heavy": "Rising Uppercut Elbow (Sok Ngad): leaning back and driving a fierce vertical rising uppercut elbow high into the air (anti-air), then recovering.",
            "jump_heavy": "Diving Axe Kick: mid-air raising the front leg high and bringing the heel crashing heavily downward-forward in a Muay Boran diving kick.",
        },
    },
    "zeus": {
        "bg": "Plain flat solid dark green background (#1E5A32)",
        "desc": "Zeus, king of the Greek gods: tall and muscular, long flowing white hair and full white beard, white Greek robe draped over one shoulder, gold arm cuffs, gold laurel crown, gold cape, sandals, holding a glowing golden thunderbolt in his right hand in EVERY frame.",
        "moves": {
            "forward_light": "Advancing Bolt Jab: stepping forward thrusting his glowing golden thunderbolt straight forward in a crisp mid strike, cape billowing, then recovering.",
            "back_light": "Backstep Palm Check: leaning slightly back while snapping a sharp defensive electric backhand strike forward with his thunderbolt hand.",
            "jump_light": "Mid-Air Bolt Flick: airborne with cape flaring, snapping a fast downward-forward jab with the golden thunderbolt, then pulling back.",
            "forward_heavy": "Olympian Lunging Smash: deep powerful forward lunge slamming the crackling golden thunderbolt forward in a heavy overhead arc, then recovering.",
            "back_heavy": "Rising Sky-Bolt Anti-Air: planting back foot and thrusting the golden thunderbolt steeply upward into the sky in an electric uppercut arc, then recovering.",
            "jump_heavy": "Diving Thunder Slam: mid-air raising the golden thunderbolt high overhead with both arms, then slamming it heavily downward-forward.",
        },
    },
    "thor": {
        "bg": "Plain flat solid light gray background (#C9C9C9)",
        "desc": "Thor, Norse God of Thunder: towering muscular god with wild flowing red hair and braided red beard (NO helmet), brown leather vest over chainmail sleeves, steel bracers and belt, gray trousers and wrapped boots, holding his heavy gray iron war hammer Mjolnir in his right hand in EVERY frame.",
        "ult_1": ("ultimate_1", 4, "2x2", "4:3", "a 2 by 2 grid of exactly 4 frames, 2 frames in the top row and 2 in the bottom row, read left to right then top to bottom", False,
                  "Moving Ultimate Part 1 (Ragnarok Skyward Leap): leaping thunderously skyward spinning Mjolnir crackling with cyan lightning, coiling mid-air with red hair billowing to unleash storm power."),
        "ult_2": ("ultimate_2", 4, "2x2", "4:3", "a 2 by 2 grid of exactly 4 frames, 2 frames in the top row and 2 in the bottom row, read left to right then top to bottom", False,
                  "Moving Ultimate Part 2 (Mjolnir Meteor Hammer Slam): raising Mjolnir overhead with both arms mid-air surrounded by crisp electric sparks, diving diagonally downward hammer-first, crashing down into a colossal ground-shattering slam."),
        "moves": {
            "forward_light": "Advancing Hammer Jab: stepping forcefully forward driving Mjolnir straight ahead in a quick mid-height bash, hair flaring, then recovering.",
            "back_light": "Backstep Hammer Check: shifting back while snapping a fast defensive horizontal swipe with Mjolnir.",
            "jump_light": "Mid-Air Hammer Swing: airborne swinging Mjolnir quickly forward-downward in a crisp air strike, then retracting.",
            "forward_heavy": "Asgardian Crushing Lunge: deep charging lunge swinging Mjolnir in a colossal forward smash with blue lightning crackle, then recovering.",
            "back_heavy": "Rising Thunder Uppercut: planting rear boot and swinging Mjolnir steeply upward into the sky (anti-air uppercut), then recovering.",
            "jump_heavy": "Diving Mjolnir Meteor: mid-air raising Mjolnir high overhead with both hands, slamming it violently downward-forward.",
        },
    },
    "susanoo": {
        "bg": "Plain flat solid dark green background (#1E5A32)",
        "desc": "Susanoo, Japanese God of Storms and Seas: fierce wild flowing black hair and full black beard, white Japanese kosode kimono top, green magatama jewel bead necklace around his neck, dark navy hakama trousers, barefoot, holding his straight Japanese storm sword Kusanagi in his right hand in EVERY frame.",
        "ult_1": ("ultimate_1", 4, "2x2", "4:3", "a 2 by 2 grid of exactly 4 frames, 2 frames in the top row and 2 in the bottom row, read left to right then top to bottom", False,
                  "Moving Ultimate Part 1 (Orochi Storm-Flash Ascent): blurring forward in a low iaido storm dash, then surging skyward in a whirling rising gale slash with Kusanagi gleaming blue and hair flaring wildly."),
        "ult_2": ("ultimate_2", 4, "2x2", "4:3", "a 2 by 2 grid of exactly 4 frames, 2 frames in the top row and 2 in the bottom row, read left to right then top to bottom", False,
                  "Moving Ultimate Part 2 (Tempest Finisher Cleave): descending through the air gripping Kusanagi overhead with both hands, unleashing a colossal downward-forward tempest cleave arc, landing in a commanding storm-god stance."),
        "moves": {
            "forward_light": "Advancing Gale Thrust: stepping swiftly forward thrusting his storm sword straight ahead at chest height, hair billowing, then recovering.",
            "back_light": "Backstep Tempest Check: shifting back while whipping a crisp defensive diagonal slash with his storm sword.",
            "jump_light": "Mid-Air Storm Flick: airborne snapping a fast downward-forward slash with his storm sword, then pulling back.",
            "forward_heavy": "Orochi Lunging Cleave: deep lunging forward dash unleashing a huge wide glowing blue horizontal sword cleave, then recovering.",
            "back_heavy": "Rising Typhoon Anti-Air: planting back foot and sweeping the storm sword steeply upward into the sky, then recovering.",
            "jump_heavy": "Diving Storm Crash: mid-air raising the storm sword overhead with both hands and crashing it heavily downward-forward.",
        },
    },
    "anubis": {
        "bg": "Plain flat solid light gray background (#C9C9C9)",
        "desc": "Anubis, Egyptian God of the Underworld: tall athletic jackal-headed god with black fur, blue-and-gold striped Egyptian nemes headdress, gold collar and arm cuffs, white Egyptian kilt with gold sash, barefoot, holding a curved bronze/gold khopesh blade in his front hand AND a long golden Was-scepter staff in his back hand in EVERY frame.",
        "ult_1": ("ultimate_1", 4, "2x2", "4:3", "a 2 by 2 grid of exactly 4 frames, 2 frames in the top row and 2 in the bottom row, read left to right then top to bottom", False,
                  "Moving Ultimate Part 1 (Underworld Levitation): rising eerily off the ground into a regal mid-air spectral hover, raising his golden Was-scepter and curved khopesh blade high with violet Duat energy glow."),
        "ult_2": ("ultimate_2", 4, "2x2", "4:3", "a 2 by 2 grid of exactly 4 frames, 2 frames in the top row and 2 in the bottom row, read left to right then top to bottom", False,
                  "Moving Ultimate Part 2 (Scales of Ma'at Phantom Lunge): streaking diagonally downward-forward in a phantom phase lunge, sweeping his curved khopesh in a devastating violet judgment cleave, landing upright in majestic composure."),
        "moves": {
            "forward_light": "Advancing Khopesh Slash: stepping forward smoothly slashing his curved golden khopesh blade forward at mid height while holding his Was-scepter in his other hand, then recovering.",
            "back_light": "Backstep Underworld Check: shifting back while snapping a sharp defensive khopesh sweep.",
            "jump_light": "Mid-Air Khopesh Flick: airborne snapping a fast downward-angled slash with his khopesh, then pulling back.",
            "forward_heavy": "Duat Lunging Cleave: deep forward lunge sweeping his khopesh in a heavy violet-energy slash arc while bracing his Was-scepter, then recovering.",
            "back_heavy": "Rising Judgment Anti-Air: leaning back and slashing his khopesh steeply upward at a 45-degree angle into the air, then recovering.",
            "jump_heavy": "Diving Jackal Slam: mid-air bringing his khopesh and Was-scepter crashing heavily downward-forward.",
        },
    },
}

MOVING_ULT_CHAMPS = ["leonidas", "caesar", "ragnar", "simo", "naikhanomtom", "thor", "susanoo", "anubis"]
DIRECTIONAL_CHAMPS = ["lapulapu", "simo", "zeus", "musashi", "caesar", "ragnar", "naikhanomtom", "thor", "susanoo", "anubis", "leonidas"]

MOVE_SPECS = [
    ("forward_light", 4, "2x2", "4:3", "a 2 by 2 grid of exactly 4 frames, 2 frames in the top row and 2 in the bottom row, read left to right then top to bottom", True),
    ("back_light", 3, "1 row", "16:9", "one row of exactly 3 frames side by side, read left to right", True),
    ("jump_light", 3, "1 row", "16:9", "one row of exactly 3 frames side by side, read left to right", False),
    ("forward_heavy", 4, "2x2", "4:3", "a 2 by 2 grid of exactly 4 frames, 2 frames in the top row and 2 in the bottom row, read left to right then top to bottom", True),
    ("back_heavy", 4, "2x2", "4:3", "a 2 by 2 grid of exactly 4 frames, 2 frames in the top row and 2 in the bottom row, read left to right then top to bottom", True),
    ("jump_heavy", 4, "2x2", "4:3", "a 2 by 2 grid of exactly 4 frames, 2 frames in the top row and 2 in the bottom row, read left to right then top to bottom", False),
]

PATH_RE = re.compile(r"((?:[A-Za-z]:\\|/)[^\s`\"']+\.(?:jpg|jpeg|png))")

async def gen_sheet(champ, anim, aspect, grid_desc, ground_feet, action_desc, skip_if_exists):
    key = f"{champ}/{anim}"
    target_path = os.path.join(SHEET_DIR, champ, f"{anim}.png")
    if key in DONE:
        return (champ, anim, "SKIPPED")
    if skip_if_exists and os.path.exists(target_path) and os.path.getsize(target_path) > 10000:
        mark_done(key)
        return (champ, anim, "SKIPPED")

    c = CHAMPIONS[champ]
    ref_path = os.path.join(REF_DIR, f"{champ}_ref.png")
    feet_line = "feet at the same ground level. " if ground_feet else "dynamic airborne / moving pose matching the action. "
    prompt = f"""Generate a single sprite sheet image matching the reference image `{ref_path}` EXACTLY in character design, chunky 16-bit pixel block size, palette, outline thickness, and background color.

Prompt:
16-bit pixel art, SNES fighting game style, chunky pixel blocks. Sprite sheet: {grid_desc}. Every frame the same size with wide empty space between frames (and between rows if 2 rows), so no figures touch or overlap. Same character at the same scale in every frame, matching the attached reference: {c['desc']} Side view, facing right, full body in every frame, {feet_line}Animation ({anim}): {action_desc} Only this one character, no opponent drawn, no floating detached projectiles. Limited palette of about 16 colors with a dark outline, light from the top left, clean crisp pixel outlines, no anti-aliasing. {c['bg']}, no shadow, no ground line, no text, no frame borders. Aspect ratio {aspect}."""

    try:
        res = await agent(prompt, schema={"type": "string"}, role=f"Gen {champ}/{anim}", type_name="image-generator")
        m = PATH_RE.search(res or "")
        if not m:
            return (champ, anim, f"ERR: no path ({str(res)[:140]})")
        src = m.group(1)
        os.makedirs(os.path.dirname(target_path), exist_ok=True)
        shutil.copy2(src, target_path)
        mark_done(key)
        return (champ, anim, f"OK ({os.path.basename(src)})")
    except Exception as e:
        return (champ, anim, f"ERR: {str(e)[:160]}")

ok_count = 0
skip_count = 0
err_count = 0
quota_hit = False

# --- STAGE 1: Dynamic Moving-Ultimate Sheets (16 sheets, highest impact!) ---
phase("Stage 1: Dynamic Moving-Ultimate Sheets (8 Champions)")
for champ in MOVING_ULT_CHAMPS:
    c = CHAMPIONS[champ]
    specs = [c["ult_1"], c["ult_2"]]
    res = await parallel(specs, lambda s: gen_sheet(champ, s[0], s[3], s[4], s[5], s[6], False))
    for ch, an, st in res:
        log(f"  [ULT] {ch}/{an}: {st}")
        if st.startswith("OK"):
            ok_count += 1
        elif st == "SKIPPED":
            skip_count += 1
        else:
            err_count += 1
            if "RESOURCE_EXHAUSTED" in st or "429" in st or "quota" in st.lower():
                quota_hit = True
    if quota_hit:
        log("Quota exhausted during Stage 1 — stopping cleanly. Progress is saved in tools/teammate_handoff/done.txt.")
        break

# --- STAGE 2: Dynamic Directional Attack Sheets (60 sheets) ---
if not quota_hit:
    for champ in DIRECTIONAL_CHAMPS:
        phase(f"Stage 2: Directional Attack Sheets ({champ})")
        res = await parallel(MOVE_SPECS, lambda s: gen_sheet(champ, s[0], s[3], s[4], s[5], CHAMPIONS[champ]["moves"][s[0]], True))
        for ch, an, st in res:
            log(f"  [DIR] {ch}/{an}: {st}")
            if st.startswith("OK"):
                ok_count += 1
            elif st == "SKIPPED":
                skip_count += 1
            else:
                err_count += 1
                if "RESOURCE_EXHAUSTED" in st or "429" in st or "quota" in st.lower():
                    quota_hit = True
        if quota_hit:
            log("Quota exhausted during Stage 2 — stopping cleanly. Progress is saved in tools/teammate_handoff/done.txt.")
            break

print(f"Summary: ok={ok_count}, skipped={skip_count}, errors={err_count}, quota_hit={quota_hit}")
