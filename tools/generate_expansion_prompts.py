#!/usr/bin/env python3
"""Build the Flow-pipeline prompt pack for the Expansion Roster.

Source of truth: GAMDES1_GUNAROK_Expansion_Roster_Spec.pdf (5 new Mortal
Champions + Poseidon). Output matches the schema of
art_source/sprites/prompts/anim_prompts.json, so the existing generation
pipeline can consume it unchanged.

Emits, per character, the full champion-parity sheet set already shipped by
the 12 main-roster champions: 36 animation sheets (144 unique drawn frames,
no reuse) plus one 700x500 cut-in portrait.

Usage:
    python tools/generate_expansion_prompts.py
"""

import io
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(ROOT, "art_source", "sprites", "prompts", "round5_expansion")

# --- Sheet standard, taken from the shipped champions -----------------------
# (animation, frames, layout) -- layout strings match manifest.csv / the packer.
SHEETS = [
    ("idle", 4, "2x2"),
    ("walk", 6, "3x2"),
    ("jump", 4, "2x2"),
    ("crouch", 2, "1 row"),
    ("block", 2, "1 row"),
    ("crouch_block", 2, "1 row"),
    ("hitstun", 2, "1 row"),
    ("knockdown", 4, "2x2"),
    ("getup", 3, "1 row"),
    ("ko", 4, "2x2"),
    ("victory", 4, "2x2"),
    ("parry", 3, "1 row"),
    ("parry_fail", 3, "1 row"),
    ("parried", 3, "1 row"),
    ("grabbed", 2, "1 row"),
    ("light", 4, "2x2"),
    ("light_2", 4, "2x2"),
    ("light_3", 4, "2x2"),
    ("heavy", 6, "3x2"),
    ("heavy_2", 5, "3 top + 2 bottom"),
    ("heavy_3", 6, "3x2"),
    ("forward_light", 4, "2x2"),
    ("back_light", 3, "1 row"),
    ("jump_light", 3, "1 row"),
    ("forward_heavy", 4, "2x2"),
    ("back_heavy", 4, "2x2"),
    ("jump_heavy", 4, "2x2"),
    ("crouch_light", 3, "1 row"),
    ("crouch_heavy", 4, "2x2"),
    ("seize", 5, "3 top + 2 bottom"),
    ("seize_throw", 6, "3x2"),
    ("skill_ground", 6, "3x2"),
    ("skill_air", 6, "3x2"),
    ("skill_low", 5, "3 top + 2 bottom"),
    ("ultimate_1", 5, "3 top + 2 bottom"),
    ("ultimate_2", 5, "3 top + 2 bottom"),
]

LAYOUT_PREAMBLE = {
    "1 row": (
        "16-bit pixel art, SNES fighting game style. Sprite sheet: one row of "
        "exactly {frames} frames side by side, read left to right, with wide "
        "empty space between frames. Same character at the same scale in every "
        "frame, "
    ),
    "2x2": (
        "16-bit pixel art, SNES fighting game style. Sprite sheet: a 2 by 2 grid "
        "of exactly 4 frames, 2 frames in the top row and 2 in the bottom row, "
        "read left to right then top to bottom. Every frame the same size with "
        "wide empty space between frames and between the two rows, so no figures "
        "touch or overlap. Same character at the same scale in every frame, "
    ),
    "3 top + 2 bottom": (
        "16-bit pixel art, SNES fighting game style. Sprite sheet: a grid of "
        "exactly 5 frames, 3 frames in the top row and 2 in the bottom row, read "
        "left to right then top to bottom. Every frame the same size with wide "
        "empty space between frames and between the two rows, so no figures touch "
        "or overlap. Same character at the same scale in every frame, "
    ),
    "3x2": (
        "16-bit pixel art, SNES fighting game style. Sprite sheet: a 3 by 2 grid "
        "of exactly 6 frames, 3 frames in the top row and 3 in the bottom row, "
        "read left to right then top to bottom. Every frame the same size with "
        "wide empty space between frames and between the two rows, so no figures "
        "touch or overlap. Same character at the same scale in every frame, "
    ),
}

TAIL = (
    "Limited palette of about 16 colors with a dark outline, light from the top "
    "left, clean pixel outlines, no anti-aliasing. Plain flat {bg} background, no "
    "shadow, no ground line, no text, no frame borders."
)

# Generic animations. {stance} / {weapon} / {he} / {his} / {him} are filled per
# character. These mirror the shipped champions' wording so the new sheets read
# as the same animation set.
GENERIC = {
    "idle": "breathing idle in the fighting stance ({stance}), slight up-and-down bob, clothing and hair moving gently.",
    "walk": "walking forward cycle, keeping the fighting stance ({stance}).",
    "jump": "jump: rising with legs extended, apex with knees tucked, falling with legs reaching down, landing with knees bent; {weapon_short} held in every frame.",
    "crouch": "dropping from the fighting stance into a low crouch, then holding the crouch with {weapon_short} ready.",
    "block": "standing guard, {guard} with the body braced; then sliding back slightly as a blow hits the guard.",
    "crouch_block": "crouching low, {guard} in front of the body; then bracing as a blow hits the guard.",
    "hitstun": "getting hit in the body: recoiling backward with head snapped back and guard dropping, then starting to recover.",
    "knockdown": "knocked off {his} feet: hit hard while standing, falling backward, body tilting toward the ground, landing flat on {his} back with {weapon_short} still in hand.",
    "getup": "getting up: lying on {his} back, pushing up onto one knee, back in the fighting stance.",
    "ko": "defeated: staggering, dropping to one knee, falling, lying still on the ground. No blood.",
    "victory": "victory: standing tall, {victory_pose}, ending in a proud pose.",
    "parry": "parry: {parry_motion} to deflect an attack, then a confident ready pose.",
    "parry_fail": "mistimed parry: {parry_motion} too early at nothing, overextending and off balance, then fumbling back toward guard.",
    "parried": "off balance after {his} attack was deflected: reeling backward, arms thrown wide open, body exposed, wobbling.",
    "grabbed": "being grabbed: jerked forward off balance with the guard broken open, then struggling and leaning back. Only this one character, no opponent drawn.",
    "seize": "grab attempt: {weapon_short} tucked against the body, lunging forward with the free hand open, reaching for an opponent's shoulder at full arm extension, hand closing on empty air, then pulling back. Only this one character, no opponent drawn.",
    "seize_throw": "{throw} Only this one character, no opponent drawn.",
}

CHARACTERS = {
    "magellan": {
        "art_id": "magellan",
        "name": "Ferdinand Magellan",
        "pron": {"he": "he", "his": "his", "him": "him"},
        "bg": "light gray",
        "ref": (
            "Ferdinand Magellan, 16th century conquistador explorer: steel morion "
            "helmet with a crimson plume, polished steel breastplate over a navy "
            "blue doublet, crimson sash across the chest, dark breeches and tall "
            "leather boots, a slim steel rapier in his right hand and a brass "
            "flintlock pistol holstered at his left hip, short dark beard"
        ),
        "cutin": (
            "rapier raised high in a fencer's salute while his free hand draws the "
            "flintlock pistol across his body, shouting a command, crimson plume "
            "and sash flaring"
        ),
        "stance": (
            "rapier held forward in a fencer's en-garde point at shoulder height, "
            "left hand resting near the holstered flintlock, narrow side-on stance "
            "with the front knee bent"
        ),
        "weapon_short": "the rapier",
        "guard": "turning the breastplate forward and raising the rapier guard across the face",
        "parry_motion": "beating the rapier blade sharply sideways",
        "victory_pose": "raising the rapier overhead and sweeping it down into a formal salute",
        "throw": (
            "Pommel Throw with an invisible opponent: holding an unseen opponent's "
            "collar, pulling them in, driving the rapier pommel into them, then a "
            "hard two-arm shove forward, returning to the fighting stance."
        ),
        "moves": {
            "light": "Rapier Flick: a short straight one-handed rapier thrust at head height: small pull-back, blade snapping forward to full reach, then two frames recovering to the en-garde stance.",
            "light_2": "Quick reverse rapier flick: whipping the rapier back across the body in a fast reverse cut at chest height, then recovering to the en-garde stance.",
            "light_3": "Point-blank pistol-whip snap: drawing the flintlock and snapping its brass butt across the opponent's jaw at close range, then recovering with the pistol lowered. No muzzle flash or smoke drawn.",
            "heavy": "Conquistador Thrust: gripping the rapier with the shoulder turned fully side-on, a slow deep wind-up pulling the blade far back, then stepping forward and driving a very long lunging thrust straight ahead at stomach height, blade fully extended, then a slow recovery.",
            "heavy_2": "Rising diagonal rapier lunge: coiling low, then exploding upward with a rising diagonal rapier thrust that lifts the front foot off the ground, then recovering.",
            "heavy_3": "Full fencing lunge finisher: a long deep fencing lunge with the rapier at maximum extension and the rear leg straight, free hand thrown back, then bringing the flintlock across for a point-blank shot at the end of the lunge, then standing out of the lunge. No muzzle flash, smoke or projectile drawn.",
            "forward_light": "stepping forward with a quick advancing rapier beat-and-thrust at chest height, then back to stance.",
            "back_light": "stepping back while flicking a short defensive rapier cut at the air ahead, then back to stance.",
            "jump_light": "in mid-air, a quick downward-angled rapier poke with the legs tucked.",
            "forward_heavy": "a committed advancing fleche: launching off the front foot into a long running rapier thrust, landing forward, then recovering.",
            "back_heavy": "retreating vault: hopping backward and firing the flintlock downward at the floor ahead, landing in stance. No muzzle flash, smoke or projectile drawn.",
            "jump_heavy": "in mid-air, a heavy overhead rapier chop swung down past the body, legs trailing.",
            "crouch_light": "while crouching low, a quick rapier poke at ankle height: pull-back, fast low stab at full reach, back to the crouch.",
            "crouch_heavy": "while crouching low, a sweep: winding up, sweeping the rapier along the ground at full reach to trip the legs, follow-through, back to the crouch.",
            "skill_ground": "Flintlock Volley: drawing the brass flintlock, levelling it forward at mid height with the arm fully extended, firing with the arm kicking back from recoil, then holstering and returning to stance. No muzzle flash, smoke or projectile drawn.",
            "skill_air": "Rigging Drop: in mid-air raising the rapier overhead point-down, tilting forward, plunging diagonally down and forward with the rapier aimed at the ground (2 frames), landing in a crouch with the blade driven down, rising back to stance.",
            "skill_low": "Deck Sweep: dropping into a very low profile, sweeping the rapier along the floor in a wide low arc at full reach, holding the extension, rising back to stance.",
            "ultimate_1": "Armada Broadside, part 1: raising the rapier straight overhead and shouting a command to the fleet, holding the raised salute while the coat and plume flare, then bracing side-on with the rapier swept down and pointed forward (5 frames). No cannonballs, smoke or explosions drawn.",
            "ultimate_2": "Armada Broadside, part 2: holding the pointed-forward command pose as the bombardment lands, bracing against the blast with the free arm raised, then straightening into a proud victorious stance with the rapier lowered. No cannonballs, smoke or explosions drawn.",
        },
    },
    "genghis_khan": {
        "art_id": "genghis_khan",
        "name": "Genghis Khan",
        "pron": {"he": "he", "his": "his", "him": "him"},
        "bg": "light gray",
        "ref": (
            "Genghis Khan, 13th century Mongol warlord: fur-trimmed crimson and "
            "gold lamellar armor, a spiked Mongol steel helm with a long horsehair "
            "plume, a curved Turko-Mongol saber in his right hand, a composite "
            "recurve bow slung across his back, heavy leather riding boots, thin "
            "braided beard"
        ),
        "cutin": (
            "curved saber raised high across his body mid war cry, the recurve bow "
            "visible over his shoulder, horsehair plume and fur collar whipping in "
            "the steppe wind"
        ),
        "stance": (
            "saber held high and angled across the body, left hand open and "
            "forward, weight on the front foot, recurve bow across his back"
        ),
        "weapon_short": "the saber",
        "guard": "turning the lamellar shoulder forward and raising the saber flat across the face",
        "parry_motion": "slapping the saber sharply outward",
        "victory_pose": "raising the saber overhead with a roaring war cry and drawing the bow across his chest",
        "throw": (
            "Saddle Throw with an invisible opponent: holding an unseen opponent's "
            "collar, hauling them in, driving a forearm and saber guard into them, "
            "then a violent two-arm throw forward, returning to the fighting stance."
        ),
        "moves": {
            "light": "Saber Slash: a quick one-handed curved-saber cut at head height: small pull-back, blade snapping across to full reach, then two frames recovering to stance.",
            "light_2": "Backhand curved-saber hook: whipping the saber back the other way in a fast backhand hook at chest height, then recovering to stance.",
            "light_3": "Armored forearm bash: stepping in and smashing the lamellar forearm bracer forward into the opponent's face, saber held wide, then recovering to stance.",
            "heavy": "Khan's Cleave: gripping the saber in both hands, a slow heavy wind-up pulling it far behind the head, then stepping forward and swinging a very long overhead cleave down and through, then a slow recovery.",
            "heavy_2": "Rising saber uppercut cleave: coiling low, then ripping the saber upward in a rising diagonal cleave that lifts him onto his toes, then recovering.",
            "heavy_3": "Leaping two-handed steppe smash: leaping up with the saber raised in both hands overhead, hanging at the apex, then crashing it down into the floor with a deep landing crouch, then rising to stance. No shockwave or dust drawn.",
            "forward_light": "stepping forward with a quick advancing saber slash across the body, then back to stance.",
            "back_light": "stepping back while flicking a short defensive saber cut at the air ahead, then back to stance.",
            "jump_light": "in mid-air, a quick downward saber slash with the legs tucked.",
            "forward_heavy": "armored shoulder tackle into a wide curved-saber cleave: lowering the shoulder, charging forward, then opening into a broad saber cleave, then recovering.",
            "back_heavy": "Parthian turn: leaping backward while twisting to draw the recurve bow and loose an arrow straight ahead, landing in stance. No arrow or projectile drawn.",
            "jump_heavy": "in mid-air, a heavy overhead two-handed saber chop swung down past the body, legs trailing.",
            "crouch_light": "while crouching low, a quick saber cut at ankle height: pull-back, fast low slash at full reach, back to the crouch.",
            "crouch_heavy": "while crouching low, a sweep: winding up, sweeping the saber along the ground at full reach to take the legs out, follow-through, back to the crouch.",
            "skill_ground": "Recurve Volley: pulling the composite recurve bow off his back, drawing it to full tension, loosing a high angled shot, immediately drawing and loosing a second lower shot, then slinging the bow back and returning to stance. No arrows or projectiles drawn.",
            "skill_air": "Falcon Dive: in mid-air raising the saber overhead, tilting forward, diving diagonally down and forward with a descending crescent chop (2 frames), landing in a deep crouch with the saber swept through the floor, rising back to stance.",
            "skill_low": "Stirrup Slash: dropping into a low sliding stance, sliding forward along the floor with the saber thrust ahead in a low undercut, holding the slide, rising back to stance.",
            "ultimate_1": "Steppe Storm, part 1: raising a curved war horn to his lips and blowing a long blast, holding the horn raised, then dropping it and sweeping the saber out wide to command the charge (5 frames). No riders, horses or arrows drawn.",
            "ultimate_2": "Steppe Storm, part 2: holding the commanding pose as the charge passes, then leaping high with the saber raised in both hands and driving a two-handed execution cleave straight down, finishing standing tall over the strike. No riders, horses or arrows drawn.",
        },
    },
    "sun_tzu": {
        "art_id": "sun_tzu",
        "name": "Sun Tzu",
        "pron": {"he": "he", "his": "his", "him": "him"},
        "bg": "light gray",
        "ref": (
            "Sun Tzu, ancient Chinese scholar-general: flowing jade green and cream "
            "silk scholar-general robes with bronze lamellar shoulder guards, hair "
            "in a topknot with a bronze crown band, long thin grey beard, a straight "
            "double-edged bronze Jian sword in his right hand and a steel-ribbed "
            "folding war fan in his left hand"
        ),
        "cutin": (
            "war fan snapped wide open across his chest while the Jian is held level "
            "and ready, calm piercing stare, jade silk sleeves billowing"
        ),
        "stance": (
            "Jian held low and level pointing forward, war fan raised open in front "
            "of the chest, upright balanced stance with the robes settling"
        ),
        "weapon_short": "the Jian and fan",
        "guard": "raising the open war fan flat in front of the face with the Jian drawn back",
        "parry_motion": "snapping the open war fan sharply sideways",
        "victory_pose": "snapping the war fan closed and sweeping the Jian into a calm formal salute",
        "throw": (
            "Pressure Point Throw with an invisible opponent: catching an unseen "
            "opponent's wrist with the fan hand, pulling them off balance, striking "
            "the Jian pommel into them, then guiding them past with a sharp two-arm "
            "redirect, returning to the fighting stance."
        ),
        "moves": {
            "light": "Jian Poke: a quick straight one-handed Jian thrust at head height: small pull-back, blade snapping forward to full reach, then two frames recovering to stance.",
            "light_2": "Folding war-fan snap strike: snapping the folded war fan across the opponent's temple in a short fast arc, then recovering to stance.",
            "light_3": "Fast Jian horizontal cut: a clean level horizontal Jian cut sweeping across at chest height, then recovering to stance.",
            "heavy": "Scholar's Edge: gripping the Jian in both hands, a slow measured wind-up drawing it back beside the head, then stepping forward and driving a very long precise thrust straight ahead, then a slow recovery.",
            "heavy_2": "Spinning fan-and-blade lift: spinning once with the open fan sweeping wide, then ripping the Jian upward in a rising lift that carries him onto his toes, then recovering.",
            "heavy_3": "Centered calligraphy thrust finisher: settling into a perfectly centred stance, drawing the Jian back level with both hands, then driving one absolutely straight committed thrust forward at full extension, holding the finish, then lowering the blade. No ink, glow or seal drawn.",
            "forward_light": "stepping forward with a quick advancing Jian thrust at chest height, then back to stance.",
            "back_light": "stepping back while flicking the folded fan at the air ahead, then back to stance.",
            "jump_light": "in mid-air, a quick downward fan swat with the legs tucked.",
            "forward_heavy": "low-stance dash-through strike: dropping very low and dashing forward past the guard with the Jian trailing in a long cut, then rising to stance.",
            "back_heavy": "fan-guard counter: sweeping back behind the open fan, then stepping through into a sharp Jian rib-thrust, returning to stance.",
            "jump_heavy": "in mid-air, a heavy two-handed Jian chop swung down past the body, robes trailing.",
            "crouch_light": "while crouching low, a quick fan sweep at ankle height: pull-back, fast low swat at full reach, back to the crouch.",
            "crouch_heavy": "while crouching low, a sweep: winding up, sweeping the Jian along the ground at full reach to take the legs out, follow-through, back to the crouch.",
            "skill_ground": "Gale of Five Elements: snapping the war fan wide open, drawing it back across the chest, then sweeping it forward in a broad fanning arc with the sleeve streaming, holding the sweep, returning to stance. No wind, wave or projectile drawn.",
            "skill_air": "Falling Leaf: in mid-air opening the fan wide to stall and hang suspended with the robes spread (2 frames), then tilting and stabbing the Jian in a sharp diagonal downward poke, landing lightly in stance.",
            "skill_low": "Hidden Bamboo: dropping low and sweeping the folded fan along the floor, then whipping the Jian tip upward in a rising launcher that straightens him fully upright, returning to stance.",
            "ultimate_1": "Art of War, part 1: snapping the war fan wide open in front of his face and holding it as the arena stills, then lowering it to reveal a cold stare and drawing the Jian back level (5 frames). No scroll, calligraphy or glow drawn.",
            "ultimate_2": "Art of War, part 2: four alternating precision Jian strikes, stepping through to the left then to the right with the blade at full extension each time, finishing in a perfectly centred stance with the Jian held level at the heart and the fan closed. No scroll, calligraphy, ink or glow drawn.",
        },
    },
    "jack_the_ripper": {
        "art_id": "jack_the_ripper",
        "name": "Jack the Ripper",
        "pron": {"he": "he", "his": "his", "him": "him"},
        "bg": "light gray",
        "ref": (
            "Jack the Ripper, Victorian London killer: tattered charcoal grey "
            "greatcoat with a high raised collar, a tilted dark top hat shadowing "
            "glowing pale eyes, a crimson scarf, dark gloves, and twin gleaming "
            "surgical scalpels held in a reverse grip"
        ),
        "cutin": (
            "leaning forward out of the shadow of his top hat with both scalpels "
            "crossed in front of his face in reverse grip, pale eyes glowing, coat "
            "collar and crimson scarf swirling"
        ),
        "stance": (
            "both scalpels held low in a reverse grip, body coiled and hunched "
            "forward on the balls of the feet, greatcoat hanging open"
        ),
        "weapon_short": "both scalpels",
        "guard": "crossing both scalpels in front of the face behind the raised coat collar",
        "parry_motion": "snapping one scalpel sharply outward across the body",
        "victory_pose": "straightening slowly and snapping the greatcoat shut with both scalpels lowered",
        "throw": (
            "Alley Throw with an invisible opponent: catching an unseen opponent's "
            "collar, dragging them in close, driving a scalpel pommel into them, "
            "then hurling them past with a sharp two-arm twist, returning to the "
            "fighting stance."
        ),
        "moves": {
            "light": "Scalpel Slice: a quick reverse-grip scalpel slash at head height: small pull-back, blade snapping across to full reach, then two frames recovering to stance.",
            "light_2": "Reverse off-hand scalpel cross: cutting back the other way with the off-hand scalpel in a fast crossing slash at chest height, then recovering to stance.",
            "light_3": "Spinning twin-blade flick: spinning on the spot and flicking both scalpels outward in a crossing double cut, then recovering to stance.",
            "heavy": "Surgeon's Work: drawing both scalpels far back with the shoulders coiled, a slow menacing wind-up, then lunging forward and driving both blades ahead in a long committed double stab, then a slow recovery.",
            "heavy_2": "Rising double-scalpel slash: coiling very low, then tearing both scalpels upward in a rising double slash that lifts him off his heels, then recovering.",
            "heavy_3": "Vanishing fog X-cross execution: dropping into a crouch as the greatcoat flares wide to hide the body, then exploding upward and slashing both scalpels through a huge X-shaped cross in front of him at full extension, then snapping the coat shut. No fog, mist or blood drawn.",
            "forward_light": "stepping forward with a quick advancing scalpel slash across the body, then back to stance.",
            "back_light": "stepping back while flicking a short defensive scalpel cut at the air ahead, then back to stance.",
            "jump_light": "in mid-air, a quick downward scalpel slash with the legs tucked.",
            "forward_heavy": "mist blink: dropping low with the coat flaring wide around him, then rising on the far side into a fast back-slash with both scalpels, returning to stance. No fog or mist drawn.",
            "back_heavy": "phantom step: back-flipping away with the coat spiralling, landing in a low crouched stance. No smoke or decoy drawn.",
            "jump_heavy": "in mid-air, a heavy descending twin-blade cross-slash with both arms swept down past the body, legs trailing.",
            "crouch_light": "while crouching low, a quick scalpel cut at ankle height: pull-back, fast low slash at full reach, back to the crouch.",
            "crouch_heavy": "while crouching low, a sweep: winding up, sweeping a scalpel along the ground at full reach to take the legs out, follow-through, back to the crouch.",
            "skill_ground": "Twin Scalpel Fan: drawing three throwing knives from inside the greatcoat, winding the arm back across the body, then snapping it forward to throw them low in a tight spread, following through, returning to stance. No knives in flight or projectiles drawn.",
            "skill_air": "Alley Pounce: in mid-air drawing both scalpels up and back, tilting steeply forward, plunging down and forward in a descending twin-blade cross-slash (2 frames), landing in a deep crouch, rising back to stance.",
            "skill_low": "Ankle Sever: dropping into a very low crouching slide, sliding forward with both scalpels sweeping the floor in a double low cut, holding the slide, snapping back up to stance.",
            "ultimate_1": "Whitechapel Mist, part 1: pulling the top hat brim down and the coat collar up until the face is almost hidden, holding the shrouded pose, then crouching and exploding into a forward dash with both scalpels trailing behind (5 frames). No fog, mist or gaslight drawn.",
            "ultimate_2": "Whitechapel Mist, part 2: four razor-sharp crossing X-slash passes, dashing through and slashing both scalpels at full extension while facing alternately right and left, finishing by snapping the greatcoat shut and standing perfectly still with the hat brim low. No fog, mist or blood drawn.",
        },
    },
    "joan_of_arc": {
        "art_id": "joan_of_arc",
        "name": "Joan of Arc",
        "pron": {"he": "she", "his": "her", "him": "her"},
        # Spec: dark green packer background protects her white banner and silver armour.
        "bg": "dark green",
        "ref": (
            "Joan of Arc, French warrior saint: gleaming silver plate armor over a "
            "royal blue and gold fleur-de-lis tabard, short bobbed dark hair and no "
            "helmet, a tall white and gold war banner lance in her left hand and a "
            "sanctified longsword in her right hand"
        ),
        "cutin": (
            "war banner lance raised high with the white and gold banner unfurling "
            "behind her while the longsword is held forward across her body, chin "
            "lifted in defiant prayer"
        ),
        "stance": (
            "banner lance planted upright at her left side, longsword raised across "
            "the body at chest height, upright armoured guard with the tabard "
            "settling"
        ),
        "weapon_short": "the banner lance and longsword",
        "guard": "turning the silver pauldron forward and bringing the banner pole across the body",
        "parry_motion": "sweeping the banner pole sharply across the body",
        "victory_pose": "planting the banner lance and raising the longsword overhead in thanks",
        "throw": (
            "Banner Throw with an invisible opponent: catching an unseen opponent's "
            "collar with the sword hand, hauling them in, driving the banner pole "
            "butt into them, then shoving them away with a strong two-arm push, "
            "returning to the fighting stance."
        ),
        "moves": {
            "light": "Sword Cut: a quick one-handed longsword cut at head height: small pull-back, blade snapping across to full reach, then two frames recovering to stance.",
            "light_2": "Banner-pole hilt jab: driving the butt of the banner pole forward in a short sharp jab at chest height, then recovering to stance.",
            "light_3": "Quick longsword horizontal cut: a clean level horizontal longsword cut sweeping across at chest height, then recovering to stance.",
            "heavy": "Crusader's Cleave: gripping the longsword in both hands with the banner tucked under one arm, a slow heavy wind-up drawing it back over the shoulder, then stepping forward and swinging a very long overhead cleave down and through, then a slow recovery.",
            "heavy_2": "Rising radiant sword uppercut: coiling low, then driving the longsword upward in a rising uppercut arc that lifts her onto her toes, then recovering. No glow or light drawn.",
            "heavy_3": "Two-handed banner-lance slam: raising the banner lance overhead in both hands with the banner streaming straight up, hanging at the top of the lift, then slamming the lance down into the floor with a deep armoured landing, then rising to stance. No glow, light or shockwave drawn.",
            "forward_light": "stepping forward with a quick advancing longsword cut across the body, then back to stance.",
            "back_light": "stepping back while sweeping the banner pole across the air ahead, then back to stance.",
            "jump_light": "in mid-air, a quick downward longsword cut with the legs tucked.",
            "forward_heavy": "armored banner-lance thrust: lowering the banner lance level and marching forward behind it with the shoulder set, driving the lance ahead at full extension, then recovering to stance.",
            "back_heavy": "aegis sweep: stepping back and sweeping the banner in a wide protective arc across the body, settling into stance. No glow or light drawn.",
            "jump_heavy": "in mid-air, a heavy two-handed longsword chop swung down past the body, banner and tabard trailing.",
            "crouch_light": "while crouching low, a quick longsword cut at ankle height: pull-back, fast low slash at full reach, back to the crouch.",
            "crouch_heavy": "while crouching low, a sweep: winding up, sweeping the banner pole along the ground at full reach to take the legs out, follow-through, back to the crouch.",
            "skill_ground": "Sanctified Pillar: raising the war banner lance high in both hands, driving its point down into the arena floor ahead of her, bracing both hands on the planted pole with the head bowed, holding the plant, then pulling it free and returning to stance. No beam, glow or light drawn.",
            "skill_air": "Heavenly Cleave: in mid-air swinging the longsword up in a rising arc, continuing it over the top (2 frames), then carrying it down through a descending arc, landing in a crouch, rising back to stance. No glow or light drawn.",
            "skill_low": "Banner Sweep: dropping low and sweeping the long banner pole across the floor in a wide low arc at full reach, holding the extension, rising back to stance.",
            "ultimate_1": "Orleans Radiance, part 1: raising the war banner lance overhead in both hands, driving it down to plant it at centre stage, then kneeling beside the planted banner with the longsword point-down and the head bowed in prayer (5 frames). No light, beam or glow drawn.",
            "ultimate_2": "Orleans Radiance, part 2: rising from the kneel, surging forward in an armoured charging rush with the longsword drawn back, then swinging one colossal two-handed cross-slash at full extension, finishing standing tall with the sword swept out wide. No light, beam, glow or cross drawn.",
        },
    },
    "poseidon": {
        "art_id": "poseidon",
        "name": "Poseidon",
        "pron": {"he": "he", "his": "his", "him": "him"},
        "bg": "light gray",
        "ref": (
            "Poseidon, Greek god of the sea: towering heavily muscular build with a "
            "bare torso, long wild sea-foam white hair and a full white beard, "
            "burnished bronze and teal oceanic pauldrons, a flowing abyssal blue "
            "waist drape, bare feet, wielding a gleaming three-pronged Golden "
            "Trident"
        ),
        "cutin": (
            "Golden Trident raised high in one fist with the other arm sweeping wide "
            "mid-bellow, white beard and hair thrown back, abyssal blue drape "
            "billowing"
        ),
        "stance": (
            "Golden Trident held upright and angled forward in both hands, broad "
            "imposing wide-footed stance, waist drape and beard drifting"
        ),
        "weapon_short": "the trident",
        "guard": "turning a bronze pauldron forward and bringing the trident shaft across the body",
        "parry_motion": "beating the trident shaft sharply sideways",
        "victory_pose": "raising the Golden Trident overhead in both fists with a thunderous bellow",
        "throw": (
            "Abyssal Throw with an invisible opponent: seizing an unseen opponent by "
            "the throat in one huge hand, lifting them, driving the trident shaft "
            "into them, then hurling them away with a one-armed throw, returning to "
            "the fighting stance."
        ),
        "moves": {
            "light": "Trident Jab: a quick one-handed trident jab at head height: small pull-back, prongs snapping forward to full reach, then two frames recovering to stance.",
            "light_2": "Trident shaft reverse sweep: whipping the trident shaft back across the body in a fast reverse sweep at chest height, then recovering to stance.",
            "light_3": "Triple-prong snap jab: a short explosive straight jab driving all three prongs forward at chest height, then recovering to stance.",
            "heavy": "God's Impale: gripping the trident in both hands, a slow immense wind-up hauling it far back past the shoulder, then striding forward and driving a very long two-handed thrust straight ahead, then a slow recovery.",
            "heavy_2": "Rising tidal trident uppercut: dropping low, then tearing the trident upward in a rising two-handed uppercut arc that lifts him onto the balls of his feet, then recovering. No water or spray drawn.",
            "heavy_3": "Overhead Earth-Shaker trident slam: raising the trident straight overhead in both fists at full height, hanging at the top, then crashing it down into the floor with the whole body behind it and a deep landing crouch, then rising to stance. No water, spray or shockwave drawn.",
            "forward_light": "striding forward with a quick advancing trident jab at chest height, then back to stance.",
            "back_light": "stepping back while sweeping the trident shaft across the air ahead, then back to stance.",
            "jump_light": "in mid-air, a quick downward trident stab with the legs tucked.",
            "forward_heavy": "water-jet lunge: setting the shoulder and launching into a long driving trident thrust with the rear leg straight, then recovering to stance. No water or spray drawn.",
            "back_heavy": "spinning the trident overhead in both hands while stepping back, then levelling it at the floor ahead, settling into stance. No water, geyser or spray drawn.",
            "jump_heavy": "in mid-air, a heavy two-handed overhead trident slam swung down past the body, drape trailing.",
            "crouch_light": "while crouching low, a quick trident jab at ankle height: pull-back, fast low stab at full reach, back to the crouch.",
            "crouch_heavy": "while crouching low, a sweep: winding up, sweeping the trident along the ground at full reach to take the legs out, follow-through, back to the crouch.",
            "skill_ground": "Tidal Surge: drawing the Golden Trident far back in both hands, then sweeping it in a huge arc across the body and out to full extension pointing ahead, holding the sweep with the drape streaming, returning to stance. No wave, water or spray drawn.",
            "skill_air": "Storm Plunge: in mid-air raising the trident overhead prongs-down, tilting forward, diving straight down with the trident aimed at the ground (2 frames), landing in a deep crouch with the trident driven into the floor, rising back to stance. No water, geysers or splashes drawn.",
            "skill_low": "Earth-Shaker Quake: reversing the trident and driving its butt down into the ground with both hands, leaning hard onto the planted shaft, holding the press, then wrenching it free and returning to stance. No fissure, water or shockwave drawn.",
            "ultimate_1": "Abyssal Maelstrom, part 1: raising both arms wide with the trident held high as the tempest gathers, hauling the trident back over the shoulder, then bracing side-on and levelling it straight ahead in both fists (5 frames). No water, tsunami, beam or spray drawn.",
            "ultimate_2": "Abyssal Maelstrom, part 2: holding the levelled trident thrust forward at full extension while the beam pours out, then hauling the trident up and around overhead, and finally slamming it down into the floor with both fists for the implosion, finishing standing tall. No water, tsunami, whirlpool, beam or spray drawn.",
        },
    },
}

CUTIN_TEMPLATE = (
    "16-bit pixel art portrait for a fighting game ultimate cut-in, wide 7:5 "
    "image: {ref}. Upper body from the waist up, dynamic pose: {cutin}. Facing "
    "right, intense expression, head near the top edge. Limited palette with a "
    "dark outline, light from the top left, clean pixel outlines. Plain flat {bg} "
    "background, no text. (Remove the background afterwards to make a transparent "
    "PNG.)"
)

BODY_TEMPLATE = (
    "{preamble}matching the attached reference: {ref}. Side view, facing right, "
    "full body in every frame, feet at the same ground level. Animation: {action} "
    "{tail}"
)


def build(char_key, char):
    pron = char["pron"]
    fill = dict(char)
    fill.update(pron)
    entries = [{
        "champion": char["art_id"],
        "anim": "cutin",
        "frames": 1,
        "aspect": "4:3",
        "prompt": CUTIN_TEMPLATE.format(ref=char["ref"], cutin=char["cutin"], bg=char["bg"]),
    }]
    for anim, frames, layout in SHEETS:
        if anim in char["moves"]:
            action = char["moves"][anim]
        elif anim in GENERIC:
            action = GENERIC[anim].format(**fill)
        else:
            raise KeyError("no action text for %s/%s" % (char_key, anim))
        preamble = LAYOUT_PREAMBLE[layout].format(frames=frames)
        entries.append({
            "champion": char["art_id"],
            "anim": anim,
            "frames": frames,
            "aspect": "4:3",
            "prompt": BODY_TEMPLATE.format(
                preamble=preamble,
                ref=char["ref"],
                action=action,
                tail=TAIL.format(bg=char["bg"]),
            ),
        })
    return entries


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    all_entries = []
    manifest_rows = []
    for key, char in CHARACTERS.items():
        entries = build(key, char)
        all_entries.extend(entries)
        for e in entries:
            layout = "single image" if e["anim"] == "cutin" else dict(
                (a, l) for a, _f, l in SHEETS)[e["anim"]]
            manifest_rows.append("sheets/%s/%s.png,%s,%s,%d,%s,%s,no" % (
                e["champion"], e["anim"], e["champion"], e["anim"],
                e["frames"], layout, char["bg"]))

    out_json = os.path.join(OUT_DIR, "expansion_prompts.json")
    with io.open(out_json, "w", encoding="utf-8", newline="\n") as fh:
        json.dump(all_entries, fh, indent=1, ensure_ascii=False)
        fh.write("\n")

    out_csv = os.path.join(OUT_DIR, "manifest_rows.csv")
    with io.open(out_csv, "w", encoding="utf-8", newline="\n") as fh:
        fh.write("\n".join(manifest_rows) + "\n")

    frames = sum(e["frames"] for e in all_entries if e["anim"] != "cutin")
    print("characters : %d" % len(CHARACTERS))
    print("prompts    : %d (%d per character)" % (len(all_entries), len(SHEETS) + 1))
    print("drawn frames: %d total, %d per character" % (frames, frames // len(CHARACTERS)))
    print("wrote %s" % out_json)
    print("wrote %s" % out_csv)


if __name__ == "__main__":
    main()
