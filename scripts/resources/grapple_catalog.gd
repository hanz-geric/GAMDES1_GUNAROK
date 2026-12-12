class_name GrappleCatalog
extends RefCounted

## Complete 92-entry Per-Champion Directional Command Grab Catalog (23 Champions x 4 Directions).
const DIRECTIONAL_GRABS := {
	&"leonidas": {
		&"grab_forward": {"name": "PHALANX RAM", "anims": [&"forward_light", &"heavy", &"forward_heavy"], "style": &"ram_carry", "hits": [0.60, 0.12], "sfx": &"shield_block", "fx": &"holy", "color": Color(1.00, 0.78, 0.25), "bonus": &"wall_bounce"},
		&"grab_back": {"name": "THERMOPYLAE FLIP", "anims": [&"back_light", &"seize_throw", &"back_heavy"], "style": &"pivot_stun", "hits": [0.52, 0.10], "sfx": &"hit_heavy", "fx": &"slam", "color": Color(0.95, 0.32, 0.22), "bonus": &"crumple"},
		&"grab_low": {"name": "SPARTAN SHIELD-CRUSH", "anims": [&"crouch_light", &"jump_heavy", &"skill_low"], "style": &"leaping_slam", "hits": [0.48, 0.08], "sfx": &"knockdown", "fx": &"slam", "color": Color(1.00, 0.72, 0.22), "bonus": &"launch"},
		&"grab_air": {"name": "SPEAR METEOR DROP", "anims": [&"jump_light", &"jump_heavy", &"skill_air"], "style": &"air_dive", "hits": [0.40, 0.08], "sfx": &"hit_heavy", "fx": &"holy", "color": Color(1.00, 0.82, 0.30), "bonus": &"meter_8"},
	},
	&"julius_caesar": {
		&"grab_forward": {"name": "CENTURION BREACH", "anims": [&"forward_light", &"forward_heavy", &"skill_ground"], "style": &"multi_strike", "hits": [0.72, 0.44, 0.10], "sfx": &"hit_heavy", "fx": &"holy", "color": Color(0.85, 0.45, 1.00), "bonus": &"wall_bounce"},
		&"grab_back": {"name": "RUBICON REVERSAL", "anims": [&"seize", &"back_light", &"back_heavy"], "style": &"vault_switch", "hits": [0.55, 0.12], "sfx": &"whoosh_special", "fx": &"holy", "color": Color(1.00, 0.84, 0.32), "bonus": &"crumple"},
		&"grab_low": {"name": "IMPERIAL DECREE", "anims": [&"crouch_light", &"heavy", &"skill_low"], "style": &"sky_spike", "hits": [0.50, 0.10], "sfx": &"hit_heavy", "fx": &"slam", "color": Color(0.95, 0.78, 0.28), "bonus": &"launch"},
		&"grab_air": {"name": "EAGLE TALON CRASH", "anims": [&"jump_heavy", &"skill_air", &"crouch_heavy"], "style": &"air_dive", "hits": [0.35, 0.08], "sfx": &"knockdown", "fx": &"holy", "color": Color(1.00, 0.85, 0.35), "bonus": &"meter_8"},
	},
	&"ragnar": {
		&"grab_forward": {"name": "BERSERKER BULLRUSH", "anims": [&"seize", &"forward_heavy", &"heavy"], "style": &"ram_carry", "hits": [0.64, 0.10], "sfx": &"hit_blunt_heavy", "fx": &"ballistic", "color": Color(1.00, 0.48, 0.18), "bonus": &"wall_bounce"},
		&"grab_back": {"name": "VALHALLA SUPLEX", "anims": [&"crouch_light", &"seize_throw", &"back_heavy"], "style": &"overhead_press", "hits": [0.52, 0.08], "sfx": &"knockdown", "fx": &"slam", "color": Color(1.00, 0.52, 0.20), "bonus": &"crumple"},
		&"grab_low": {"name": "AXE-HOOK EARTHBREAKER", "anims": [&"crouch_light", &"crouch_heavy", &"heavy"], "style": &"drag_whip", "hits": [0.58, 0.08], "sfx": &"knockdown", "fx": &"slam", "color": Color(1.00, 0.42, 0.16), "bonus": &"launch"},
		&"grab_air": {"name": "LONGSHIP PILEDRIVER", "anims": [&"jump_light", &"jump_heavy", &"crouch_heavy"], "style": &"air_dive", "hits": [0.30, 0.08], "sfx": &"knockdown", "fx": &"slam", "color": Color(1.00, 0.50, 0.18), "bonus": &"meter_8"},
	},
	&"musashi": {
		&"grab_forward": {"name": "IAIDO BLITZ-THROW", "anims": [&"forward_light", &"heavy", &"forward_heavy"], "style": &"blink_slash", "hits": [0.62, 0.34, 0.10], "sfx": &"hit_heavy", "fx": &"vortex", "color": Color(0.72, 0.92, 1.00), "bonus": &"wall_bounce"},
		&"grab_back": {"name": "TWO-HEAVENS REVERSAL", "anims": [&"back_light", &"seize_throw", &"back_heavy"], "style": &"pivot_stun", "hits": [0.48, 0.12], "sfx": &"hit_heavy", "fx": &"clinch", "color": Color(0.75, 0.94, 1.00), "bonus": &"crumple"},
		&"grab_low": {"name": "WATER-STANCE SWEEP", "anims": [&"crouch_light", &"skill_low", &"back_heavy"], "style": &"sky_spike", "hits": [0.54, 0.10], "sfx": &"whoosh_special", "fx": &"vortex", "color": Color(0.65, 0.90, 1.00), "bonus": &"launch"},
		&"grab_air": {"name": "SWALLOW SKY-CUT", "anims": [&"jump_light", &"skill_air", &"jump_heavy"], "style": &"air_flurry", "hits": [0.66, 0.38, 0.10], "sfx": &"hit_heavy", "fx": &"vortex", "color": Color(0.78, 0.95, 1.00), "bonus": &"meter_8"},
	},
	&"lapu_lapu": {
		&"grab_forward": {"name": "MACTAN WAVE-RUSH", "anims": [&"forward_light", &"forward_heavy", &"skill_ground"], "style": &"ram_carry", "hits": [0.66, 0.36, 0.10], "sfx": &"hit_heavy", "fx": &"vortex", "color": Color(0.28, 0.96, 0.90), "bonus": &"wall_bounce"},
		&"grab_back": {"name": "KALASAG SHOULDER-TOSS", "anims": [&"seize", &"back_light", &"back_heavy"], "style": &"vault_switch", "hits": [0.50, 0.10], "sfx": &"whoosh_special", "fx": &"vortex", "color": Color(0.28, 0.96, 0.90), "bonus": &"crumple"},
		&"grab_low": {"name": "KAMPILAN RISING-TIDE", "anims": [&"crouch_light", &"jump_heavy", &"crouch_heavy"], "style": &"leaping_slam", "hits": [0.55, 0.10], "sfx": &"hit_heavy", "fx": &"vortex", "color": Color(0.30, 0.98, 0.92), "bonus": &"launch"},
		&"grab_air": {"name": "REEF-BREAKER DROP", "anims": [&"jump_heavy", &"skill_air", &"crouch_heavy"], "style": &"air_dive", "hits": [0.42, 0.08], "sfx": &"knockdown", "fx": &"vortex", "color": Color(0.28, 0.96, 0.90), "bonus": &"meter_8"},
	},
	&"crazy_horse": {
		&"grab_forward": {"name": "STAMPEDE TACKLE", "anims": [&"forward_light", &"seize_throw", &"forward_heavy"], "style": &"ram_carry", "hits": [0.60, 0.10], "sfx": &"hit_blunt_heavy", "fx": &"ballistic", "color": Color(1.00, 0.70, 0.30), "bonus": &"wall_bounce"},
		&"grab_back": {"name": "WEST-WIND WHIP", "anims": [&"back_light", &"heavy", &"back_heavy"], "style": &"drag_whip", "hits": [0.54, 0.10], "sfx": &"whoosh_special", "fx": &"ballistic", "color": Color(1.00, 0.74, 0.34), "bonus": &"crumple"},
		&"grab_low": {"name": "TOMAHAWK EARTH-HOOK", "anims": [&"crouch_light", &"jump_heavy", &"skill_low"], "style": &"leaping_slam", "hits": [0.48, 0.08], "sfx": &"knockdown", "fx": &"slam", "color": Color(1.00, 0.66, 0.26), "bonus": &"launch"},
		&"grab_air": {"name": "WAR-HAWK PLUNGE", "anims": [&"jump_light", &"jump_heavy", &"crouch_heavy"], "style": &"air_dive", "hits": [0.36, 0.08], "sfx": &"knockdown", "fx": &"ballistic", "color": Color(1.00, 0.72, 0.32), "bonus": &"meter_8"},
	},
	&"simo_hayha": {
		&"grab_forward": {"name": "BAYONET SHOVE", "anims": [&"forward_light", &"heavy", &"forward_heavy"], "style": &"recoil_blast", "hits": [0.58, 0.10], "sfx": &"rifle", "fx": &"ballistic", "color": Color(0.84, 0.96, 1.00), "bonus": &"ammo_1"},
		&"grab_back": {"name": "SNOW-GHOST ROLL", "anims": [&"back_light", &"jump_light", &"back_heavy"], "style": &"vault_switch", "hits": [0.52, 0.12], "sfx": &"whoosh_special", "fx": &"ballistic", "color": Color(0.84, 0.96, 1.00), "bonus": &"crumple"},
		&"grab_low": {"name": "WINTER TRAP SWEEP", "anims": [&"crouch_light", &"skill_low", &"crouch_heavy"], "style": &"recoil_blast", "hits": [0.46, 0.08], "sfx": &"hit_heavy", "fx": &"ballistic", "color": Color(0.82, 0.96, 1.00), "bonus": &"launch"},
		&"grab_air": {"name": "FROST-DROP KICK", "anims": [&"jump_light", &"skill_air", &"jump_heavy"], "style": &"air_toss", "hits": [0.50, 0.10], "sfx": &"rifle", "fx": &"ballistic", "color": Color(0.84, 0.96, 1.00), "bonus": &"ammo_1"},
	},
	&"nai_khanom_tom": {
		&"grab_forward": {"name": "TIGER ELBOW RUSH", "anims": [&"forward_light", &"heavy", &"forward_heavy"], "style": &"multi_strike", "hits": [0.74, 0.48, 0.14], "sfx": &"hit_blunt_heavy", "fx": &"crimson", "color": Color(1.00, 0.56, 0.22), "bonus": &"wall_bounce"},
		&"grab_back": {"name": "MUAY BORAN SWEEP", "anims": [&"back_light", &"seize_throw", &"back_heavy"], "style": &"pivot_stun", "hits": [0.54, 0.12], "sfx": &"hit_blunt_heavy", "fx": &"crimson", "color": Color(1.00, 0.52, 0.20), "bonus": &"crumple"},
		&"grab_low": {"name": "EIGHT-LIMBS LAUNCHER", "anims": [&"crouch_light", &"jump_heavy", &"crouch_heavy"], "style": &"leaping_slam", "hits": [0.64, 0.36, 0.10], "sfx": &"hit_blunt_heavy", "fx": &"crimson", "color": Color(1.00, 0.58, 0.24), "bonus": &"launch"},
		&"grab_air": {"name": "FLYING KNEE CRASH", "anims": [&"jump_light", &"jump_heavy", &"skill_air"], "style": &"air_flurry", "hits": [0.68, 0.38, 0.08], "sfx": &"hit_blunt_heavy", "fx": &"crimson", "color": Color(1.00, 0.54, 0.20), "bonus": &"meter_8"},
	},
	&"zeus": {
		&"grab_forward": {"name": "THUNDERBOLT CHARGE", "anims": [&"forward_light", &"skill_ground", &"forward_heavy"], "style": &"ram_carry", "hits": [0.64, 0.34, 0.10], "sfx": &"thunder", "fx": &"lightning", "color": Color(1.00, 0.92, 0.34), "bonus": &"wall_bounce"},
		&"grab_back": {"name": "OLYMPUS BANISH", "anims": [&"seize_throw", &"skill_ground", &"back_heavy"], "style": &"choke_drop", "hits": [0.58, 0.10], "sfx": &"thunder", "fx": &"lightning", "color": Color(1.00, 0.94, 0.38), "bonus": &"crumple"},
		&"grab_low": {"name": "AEGIS SMITE", "anims": [&"crouch_light", &"skill_low", &"heavy"], "style": &"geyser_erupt", "hits": [0.50, 0.08], "sfx": &"thunder", "fx": &"lightning", "color": Color(1.00, 0.90, 0.32), "bonus": &"launch"},
		&"grab_air": {"name": "HEAVEN'S WRATH DROP", "anims": [&"jump_heavy", &"skill_air", &"crouch_heavy"], "style": &"air_dive", "hits": [0.46, 0.08], "sfx": &"thunder", "fx": &"lightning", "color": Color(1.00, 0.94, 0.36), "bonus": &"meter_8"},
	},
	&"thor": {
		&"grab_forward": {"name": "BIFROST RAM", "anims": [&"forward_light", &"forward_heavy", &"heavy"], "style": &"ram_carry", "hits": [0.62, 0.10], "sfx": &"thunder", "fx": &"blue_lightning", "color": Color(0.28, 0.86, 1.00), "bonus": &"wall_bounce"},
		&"grab_back": {"name": "ASGARD FLING", "anims": [&"seize_throw", &"back_light", &"back_heavy"], "style": &"drag_whip", "hits": [0.52, 0.10], "sfx": &"thunder", "fx": &"blue_lightning", "color": Color(0.28, 0.86, 1.00), "bonus": &"crumple"},
		&"grab_low": {"name": "JOTUNHEIM CRUSHER", "anims": [&"crouch_light", &"seize_throw", &"skill_low"], "style": &"overhead_press", "hits": [0.50, 0.08], "sfx": &"thunder", "fx": &"blue_lightning", "color": Color(0.28, 0.86, 1.00), "bonus": &"launch"},
		&"grab_air": {"name": "SKY-BREAKER SLAM", "anims": [&"jump_light", &"jump_heavy", &"crouch_heavy"], "style": &"air_dive", "hits": [0.38, 0.08], "sfx": &"thunder", "fx": &"blue_lightning", "color": Color(0.28, 0.86, 1.00), "bonus": &"meter_8"},
	},
	&"susanoo": {
		&"grab_forward": {"name": "GALE-BLADE DRIVE", "anims": [&"forward_light", &"skill_ground", &"forward_heavy"], "style": &"blink_slash", "hits": [0.64, 0.36, 0.10], "sfx": &"hit_heavy", "fx": &"vortex", "color": Color(0.30, 0.86, 1.00), "bonus": &"wall_bounce"},
		&"grab_back": {"name": "TYPHOON REVERSAL", "anims": [&"back_light", &"skill_ground", &"back_heavy"], "style": &"orbit_toss", "hits": [0.54, 0.10], "sfx": &"whoosh_special", "fx": &"vortex", "color": Color(0.30, 0.86, 1.00), "bonus": &"crumple"},
		&"grab_low": {"name": "OROCHI UP-DRAFT", "anims": [&"crouch_light", &"skill_low", &"back_heavy"], "style": &"geyser_erupt", "hits": [0.48, 0.10], "sfx": &"whoosh_special", "fx": &"vortex", "color": Color(0.30, 0.86, 1.00), "bonus": &"launch"},
		&"grab_air": {"name": "STORM-EYE SPIRAL", "anims": [&"jump_light", &"skill_air", &"jump_heavy"], "style": &"air_flurry", "hits": [0.64, 0.36, 0.08], "sfx": &"hit_heavy", "fx": &"vortex", "color": Color(0.30, 0.86, 1.00), "bonus": &"meter_8"},
	},
	&"anubis": {
		&"grab_forward": {"name": "DUAT DRAG", "anims": [&"forward_light", &"skill_ground", &"forward_heavy"], "style": &"choke_drop", "hits": [0.64, 0.34, 0.10], "sfx": &"whoosh_special", "fx": &"soul", "color": Color(0.84, 0.44, 1.00), "bonus": &"steal_10"},
		&"grab_back": {"name": "JACKAL SHIFT", "anims": [&"back_light", &"seize_throw", &"back_heavy"], "style": &"blink_slash", "hits": [0.52, 0.10], "sfx": &"whoosh_special", "fx": &"soul", "color": Color(0.84, 0.44, 1.00), "bonus": &"crumple"},
		&"grab_low": {"name": "UNDERWORLD ERUPTION", "anims": [&"crouch_light", &"skill_low", &"heavy"], "style": &"geyser_erupt", "hits": [0.50, 0.08], "sfx": &"hit_heavy", "fx": &"soul", "color": Color(0.84, 0.44, 1.00), "bonus": &"heal_6"},
		&"grab_air": {"name": "SOUL-FALL JUDGMENT", "anims": [&"jump_heavy", &"skill_air", &"crouch_heavy"], "style": &"air_dive", "hits": [0.42, 0.08], "sfx": &"knockdown", "fx": &"soul", "color": Color(0.84, 0.44, 1.00), "bonus": &"steal_10"},
	},
	&"magellan": {
		&"grab_forward": {"name": "ARMADA CHARGE", "anims": [&"forward_light", &"forward_heavy", &"skill_ground"], "style": &"recoil_blast", "hits": [0.62, 0.12], "sfx": &"sfx_magellan_flintlock", "fx": &"ballistic", "color": Color(1.00, 0.78, 0.24), "bonus": &"wall_bounce"},
		&"grab_back": {"name": "CAPTAIN'S PARRY-FLIP", "anims": [&"back_light", &"seize_throw", &"back_heavy"], "style": &"pivot_stun", "hits": [0.52, 0.10], "sfx": &"sfx_magellan_flintlock", "fx": &"ballistic", "color": Color(1.00, 0.78, 0.24), "bonus": &"crumple"},
		&"grab_low": {"name": "DECK-SWEEP SALVO", "anims": [&"crouch_light", &"skill_low", &"crouch_heavy"], "style": &"recoil_blast", "hits": [0.54, 0.10], "sfx": &"sfx_magellan_flintlock", "fx": &"ballistic", "color": Color(1.00, 0.78, 0.24), "bonus": &"launch"},
		&"grab_air": {"name": "CROW'S NEST DROP", "anims": [&"jump_light", &"skill_air", &"jump_heavy"], "style": &"air_toss", "hits": [0.48, 0.08], "sfx": &"sfx_magellan_cannon", "fx": &"ballistic", "color": Color(1.00, 0.78, 0.24), "bonus": &"meter_8"},
	},
	&"genghis_khan": {
		&"grab_forward": {"name": "HORDE TRAMPLE", "anims": [&"forward_light", &"forward_heavy", &"heavy"], "style": &"ram_carry", "hits": [0.58, 0.12], "sfx": &"sfx_genghis_horde", "fx": &"crimson", "color": Color(1.00, 0.44, 0.16), "bonus": &"wall_bounce"},
		&"grab_back": {"name": "MONGOL WHIP-THROW", "anims": [&"back_light", &"seize_throw", &"back_heavy"], "style": &"drag_whip", "hits": [0.54, 0.10], "sfx": &"sfx_genghis_bow", "fx": &"crimson", "color": Color(1.00, 0.44, 0.16), "bonus": &"crumple"},
		&"grab_low": {"name": "KHANATE EARTH-SLAM", "anims": [&"crouch_light", &"seize_throw", &"skill_low"], "style": &"overhead_press", "hits": [0.50, 0.08], "sfx": &"sfx_genghis_horde", "fx": &"slam", "color": Color(1.00, 0.44, 0.16), "bonus": &"launch"},
		&"grab_air": {"name": "STEPPE METEOR CRUSH", "anims": [&"jump_heavy", &"skill_air", &"crouch_heavy"], "style": &"air_dive", "hits": [0.36, 0.08], "sfx": &"sfx_genghis_horde", "fx": &"crimson", "color": Color(1.00, 0.44, 0.16), "bonus": &"meter_8"},
	},
	&"sun_tzu": {
		&"grab_forward": {"name": "FORCE-FLOW THRUST", "anims": [&"forward_light", &"skill_ground", &"forward_heavy"], "style": &"orbit_toss", "hits": [0.56, 0.10], "sfx": &"sfx_suntzu_fan", "fx": &"vortex", "color": Color(0.24, 0.92, 0.72), "bonus": &"wall_bounce"},
		&"grab_back": {"name": "EMPTY-FORT REVERSAL", "anims": [&"back_light", &"seize_throw", &"back_heavy"], "style": &"pivot_stun", "hits": [0.50, 0.12], "sfx": &"sfx_suntzu_seal", "fx": &"vortex", "color": Color(0.24, 0.92, 0.72), "bonus": &"crumple"},
		&"grab_low": {"name": "JADE CYCLONE SCOOP", "anims": [&"crouch_light", &"skill_low", &"heavy"], "style": &"geyser_erupt", "hits": [0.48, 0.10], "sfx": &"sfx_suntzu_seal", "fx": &"vortex", "color": Color(0.24, 0.92, 0.72), "bonus": &"launch"},
		&"grab_air": {"name": "HEAVEN-FAN DROP", "anims": [&"jump_light", &"skill_air", &"jump_heavy"], "style": &"air_toss", "hits": [0.44, 0.08], "sfx": &"sfx_suntzu_fan", "fx": &"vortex", "color": Color(0.24, 0.92, 0.72), "bonus": &"meter_8"},
	},
	&"jack_the_ripper": {
		&"grab_forward": {"name": "FOG-RUSH EVISCERATE", "anims": [&"forward_light", &"heavy", &"forward_heavy"], "style": &"blink_slash", "hits": [0.58, 0.12], "sfx": &"sfx_jack_blade", "fx": &"crimson", "color": Color(0.95, 0.16, 0.28), "bonus": &"wall_bounce"},
		&"grab_back": {"name": "SHADOW-STEP CARVE", "anims": [&"back_light", &"crouch_light", &"back_heavy"], "style": &"blink_slash", "hits": [0.54, 0.12], "sfx": &"sfx_jack_mist", "fx": &"crimson", "color": Color(0.95, 0.16, 0.28), "bonus": &"crumple"},
		&"grab_low": {"name": "RIPPER ANKLE-SLICE", "anims": [&"crouch_light", &"skill_low", &"crouch_heavy"], "style": &"multi_strike", "hits": [0.54, 0.10], "sfx": &"sfx_jack_blade", "fx": &"crimson", "color": Color(0.95, 0.16, 0.28), "bonus": &"launch"},
		&"grab_air": {"name": "MIDNIGHT GALLOWS DROP", "anims": [&"jump_light", &"skill_air", &"jump_heavy"], "style": &"air_flurry", "hits": [0.52, 0.08], "sfx": &"sfx_jack_blade", "fx": &"crimson", "color": Color(0.95, 0.16, 0.28), "bonus": &"meter_8"},
	},
	&"joan_of_arc": {
		&"grab_forward": {"name": "ORLEANS VANGUARD", "anims": [&"forward_light", &"forward_heavy", &"skill_ground"], "style": &"ram_carry", "hits": [0.62, 0.12], "sfx": &"sfx_joan_banner", "fx": &"holy", "color": Color(1.00, 0.88, 0.36), "bonus": &"wall_bounce"},
		&"grab_back": {"name": "PALADIN REDIRECT", "anims": [&"back_light", &"seize_throw", &"back_heavy"], "style": &"vault_switch", "hits": [0.52, 0.10], "sfx": &"sfx_joan_radiance", "fx": &"holy", "color": Color(1.00, 0.88, 0.36), "bonus": &"crumple"},
		&"grab_low": {"name": "SANCTUARY LIFT", "anims": [&"crouch_light", &"skill_low", &"heavy"], "style": &"geyser_erupt", "hits": [0.50, 0.10], "sfx": &"sfx_joan_radiance", "fx": &"holy", "color": Color(1.00, 0.88, 0.36), "bonus": &"launch"},
		&"grab_air": {"name": "RADIANT DESCENT", "anims": [&"jump_heavy", &"skill_air", &"crouch_heavy"], "style": &"air_dive", "hits": [0.42, 0.08], "sfx": &"sfx_joan_radiance", "fx": &"holy", "color": Color(1.00, 0.88, 0.36), "bonus": &"meter_8"},
	},
	&"wojtek": {
		&"grab_forward": {"name": "ARTILLERY SHELL-SHOT", "anims": [&"seize", &"forward_seize", &"seize_throw"], "style": &"recoil_blast", "hits": [0.58, 0.10], "sfx": &"sfx_wojtek_artillery", "fx": &"ballistic", "color": Color(0.96, 0.74, 0.24), "bonus": &"wall_bounce"},
		&"grab_back": {"name": "MONTE CASSINO SUPLEX", "anims": [&"seize", &"back_seize", &"crouch_light"], "style": &"orbit_toss", "hits": [0.54, 0.10], "sfx": &"knockdown", "fx": &"slam", "color": Color(0.96, 0.74, 0.24), "bonus": &"crumple"},
		&"grab_low": {"name": "EARTHSHAKER MAT-MAUL", "anims": [&"crouch_seize", &"jump_up", &"crouch_light"], "style": &"leaping_slam", "hits": [0.48, 0.08], "sfx": &"hit_blunt_heavy", "fx": &"slam", "color": Color(0.96, 0.74, 0.24), "bonus": &"launch"},
		&"grab_air": {"name": "SKY BEAR-CLAW DRIVER", "anims": [&"jump_seize", &"jump_light", &"jump_heavy"], "style": &"air_flurry", "hits": [0.64, 0.34, 0.08], "sfx": &"hit_heavy", "fx": &"crimson", "color": Color(1.00, 0.62, 0.20), "bonus": &"meter_8"},
	},
	&"poseidon": {
		&"grab_forward": {"name": "TIDAL TRIDENT-DRIVE", "anims": [&"forward_light", &"forward_heavy", &"skill_ground"], "style": &"ram_carry", "hits": [0.64, 0.10], "sfx": &"sfx_poseidon_wave", "fx": &"vortex", "color": Color(0.16, 0.88, 1.00), "bonus": &"wall_bounce"},
		&"grab_back": {"name": "MAELSTROM FLING", "anims": [&"seize_throw", &"back_light", &"back_heavy"], "style": &"orbit_toss", "hits": [0.52, 0.10], "sfx": &"sfx_poseidon_wave", "fx": &"vortex", "color": Color(0.16, 0.88, 1.00), "bonus": &"crumple"},
		&"grab_low": {"name": "ABYSSAL GEYSER", "anims": [&"crouch_light", &"crouch_heavy", &"skill_low"], "style": &"geyser_erupt", "hits": [0.48, 0.08], "sfx": &"sfx_poseidon_kraken", "fx": &"vortex", "color": Color(0.16, 0.88, 1.00), "bonus": &"launch"},
		&"grab_air": {"name": "TRENCH CRASHER", "anims": [&"jump_heavy", &"skill_air", &"crouch_heavy"], "style": &"air_dive", "hits": [0.36, 0.08], "sfx": &"sfx_poseidon_kraken", "fx": &"vortex", "color": Color(0.16, 0.88, 1.00), "bonus": &"meter_8"},
	},
	&"dev_king": {
		&"grab_forward": {"name": "DEMPSEY BODY-RUSH", "desc": "4-hit advancing clinch barrage driving foes into a corner Wall-Bounce for full combo extensions.", "anims": [&"forward_light", &"light", &"forward_heavy"], "style": &"multi_strike", "hits": [0.76, 0.52, 0.28, 0.10], "sfx": &"hit_blunt_heavy", "fx": &"crimson", "color": Color(0.95, 0.24, 0.24), "bonus": &"wall_bounce"},
		&"grab_back": {"name": "PHANTOM SLIP-HOOK", "desc": "Side-switching clinch pivot into a rib-crushing hook that escapes corners and staggers.", "anims": [&"back_light", &"crouch_light", &"back_heavy"], "style": &"pivot_stun", "hits": [0.54, 0.12], "sfx": &"hit_blunt_heavy", "fx": &"crimson", "color": Color(0.95, 0.24, 0.24), "bonus": &"crumple"},
		&"grab_low": {"name": "PEEK-A-BOO UPPER", "desc": "Ducks low to snatch crouching blockers into a sky-high chin uppercut launcher.", "anims": [&"crouch_light", &"crouch_heavy", &"back_heavy"], "style": &"sky_spike", "hits": [0.58, 0.10], "sfx": &"hit_heavy", "fx": &"crimson", "color": Color(0.95, 0.24, 0.24), "bonus": &"launch"},
		&"grab_air": {"name": "SUPERMAN PUNCH DROP", "desc": "Mid-air collar snatch into a downward meteor hammer-punch (+8% Super Meter).", "anims": [&"jump_light", &"jump_heavy", &"crouch_heavy"], "style": &"air_dive", "hits": [0.42, 0.08], "sfx": &"hit_heavy", "fx": &"crimson", "color": Color(0.95, 0.24, 0.24), "bonus": &"meter_8"},
	},
	&"dev_kharl": {
		&"grab_forward": {"name": "TOPSPIN RALLY-DRIVE", "anims": [&"seize", &"grab_forward", &"grab_forward"], "style": &"multi_strike", "hits": [0.72, 0.44, 0.10], "sfx": &"hit_light", "fx": &"ballistic", "color": Color(1.00, 0.44, 0.14), "bonus": &"wall_bounce"},
		&"grab_back": {"name": "BACKHAND SPIN-FLIP", "anims": [&"seize", &"grab_back", &"grab_back"], "style": &"orbit_toss", "hits": [0.52, 0.10], "sfx": &"hit_light", "fx": &"ballistic", "color": Color(1.00, 0.44, 0.14), "bonus": &"crumple"},
		&"grab_low": {"name": "UNDERSPIN LOB-SPIKE", "anims": [&"seize", &"grab_low", &"grab_low"], "style": &"sky_spike", "hits": [0.50, 0.10], "sfx": &"hit_heavy", "fx": &"ballistic", "color": Color(1.00, 0.44, 0.14), "bonus": &"launch"},
		&"grab_air": {"name": "MATCH-POINT SMASH", "anims": [&"seize", &"grab_air", &"grab_air"], "style": &"air_toss", "hits": [0.44, 0.08], "sfx": &"hit_heavy", "fx": &"ballistic", "color": Color(1.00, 0.44, 0.14), "bonus": &"meter_8"},
	},
	&"dev_jenny": {
		&"grab_forward": {"name": "FEATHER-DASH DRIVE", "desc": "Vaulting clinch drive finishing with a full-power forehand racket smash for a corner Wall-Bounce.", "anims": [&"seize", &"grab_forward", &"grab_forward"], "style": &"vault_switch", "hits": [0.62, 0.12], "sfx": &"whoosh_special", "fx": &"vortex", "color": Color(0.22, 0.88, 1.00), "bonus": &"wall_bounce"},
		&"grab_back": {"name": "BASELINE HURRICANRANA", "desc": "Acrobatic side-switching reversal vault snapping foes into stagger to escape corners.", "anims": [&"seize", &"grab_back", &"grab_back"], "style": &"vault_switch", "hits": [0.54, 0.10], "sfx": &"whoosh_special", "fx": &"vortex", "color": Color(0.22, 0.88, 1.00), "bonus": &"crumple"},
		&"grab_low": {"name": "SHUTTLE-SCOOP LIFT", "desc": "Deep crouched underhand racket scoop whipping blockers high into the air for Altitude chases.", "anims": [&"seize", &"grab_low", &"grab_low"], "style": &"sky_spike", "hits": [0.50, 0.10], "sfx": &"whoosh_special", "fx": &"vortex", "color": Color(0.22, 0.88, 1.00), "bonus": &"launch"},
		&"grab_air": {"name": "ALTITUDE ACE SPIKE", "desc": "Signature mid-air 3-beat racket flurry popping foes up for extended aerial combos (+8% Super Meter).", "anims": [&"seize", &"grab_air", &"grab_air"], "style": &"air_flurry", "hits": [0.64, 0.34, 0.08], "sfx": &"hit_heavy", "fx": &"vortex", "color": Color(0.22, 0.88, 1.00), "bonus": &"meter_8"},
	},
	&"dev_hans": {
		&"grab_forward": {"name": "IRON BENCH-RUSH", "anims": [&"forward_light", &"forward_heavy", &"skill_ground"], "style": &"ram_carry", "hits": [0.60, 0.10], "sfx": &"hit_blunt_heavy", "fx": &"soul", "color": Color(1.00, 0.86, 0.26), "bonus": &"pump_1"},
		&"grab_back": {"name": "DEADLIFT SUPLEX", "anims": [&"crouch_light", &"seize_throw", &"back_heavy"], "style": &"overhead_press", "hits": [0.52, 0.08], "sfx": &"knockdown", "fx": &"slam", "color": Color(1.00, 0.86, 0.26), "bonus": &"crumple"},
		&"grab_low": {"name": "SQUAT-RACK LAUNCHER", "anims": [&"crouch_light", &"crouch_heavy", &"skill_ground"], "style": &"leaping_slam", "hits": [0.48, 0.08], "sfx": &"knockdown", "fx": &"slam", "color": Color(1.00, 0.86, 0.26), "bonus": &"launch"},
		&"grab_air": {"name": "OLYMPIA METEOR PRESS", "anims": [&"jump_heavy", &"skill_air", &"crouch_heavy"], "style": &"air_dive", "hits": [0.36, 0.08], "sfx": &"knockdown", "fx": &"soul", "color": Color(1.00, 0.86, 0.26), "bonus": &"pump_1"},
	},
	&"dev_kei": {
		&"grab_forward": {"name": "CRIMSON NITRO-DRAG", "anims": [&"forward_light", &"skill_ground", &"forward_heavy"], "style": &"ram_carry", "hits": [0.64, 0.32, 0.10], "sfx": &"hit_heavy", "fx": &"crimson", "color": Color(0.95, 0.16, 0.20), "bonus": &"wall_bounce"},
		&"grab_back": {"name": "VOID BLINK-REVERSAL", "anims": [&"back_light", &"seize_throw", &"back_heavy"], "style": &"blink_slash", "hits": [0.54, 0.12], "sfx": &"hit_heavy", "fx": &"crimson", "color": Color(0.95, 0.16, 0.20), "bonus": &"crumple"},
		&"grab_low": {"name": "HELLFIRE ERUPTION", "anims": [&"crouch_light", &"skill_low", &"crouch_heavy"], "style": &"geyser_erupt", "hits": [0.50, 0.08], "sfx": &"knockdown", "fx": &"crimson", "color": Color(0.95, 0.16, 0.20), "bonus": &"launch"},
		&"grab_air": {"name": "CATACLYSM SKY-SLAM", "anims": [&"jump_heavy", &"skill_air", &"crouch_heavy"], "style": &"air_dive", "hits": [0.38, 0.08], "sfx": &"knockdown", "fx": &"crimson", "color": Color(0.95, 0.16, 0.20), "bonus": &"meter_8"},
	},
}


## Every champion has ONE unique signature Combo-Extender directional grab (different across archetypes!).
## Their other 3 directional grabs are distinct utility enders (hard knockdown, wall-carry, meter/ammo/soul gain).
const COMBO_EXTENDER_DIR := {
	# Air-Combo Specialists -> Air + U+O stays suspended in mid-air & extends air combos!
	&"musashi": &"grab_air",
	&"lapu_lapu": &"grab_air",
	&"susanoo": &"grab_air",
	&"jack_the_ripper": &"grab_air",
	&"dev_jenny": &"grab_air",
	&"nai_khanom_tom": &"grab_air",
	&"dev_kharl": &"grab_air",
	# Rushdown / Vanguard Specialists -> Forward (→ + U+O) bounces opponent back for combo extension!
	&"leonidas": &"grab_forward",
	&"julius_caesar": &"grab_forward",
	&"crazy_horse": &"grab_forward",
	&"genghis_khan": &"grab_forward",
	&"dev_king": &"grab_forward",
	&"dev_kei": &"grab_forward",
	&"joan_of_arc": &"grab_forward",
	&"zeus": &"grab_forward",
	# Heavy Grapplers -> Down (↓ + U+O) Earthshaker Ground-Bounce Launcher!
	&"ragnar": &"grab_low",
	&"thor": &"grab_low",
	&"poseidon": &"grab_low",
	&"dev_hans": &"grab_low",
	&"wojtek": &"grab_low",
	# Tactical Counter / Tricksters -> Back (← + U+O) Side-Switch Crumple Combo Extender!
	&"sun_tzu": &"grab_back",
	&"anubis": &"grab_back",
	&"magellan": &"grab_back",
	&"simo_hayha": &"grab_back",
}


static func get_grab(cid: StringName, g_move: StringName) -> Dictionary:
	if DIRECTIONAL_GRABS.has(cid):
		var cdict: Dictionary = DIRECTIONAL_GRABS[cid]
		if cdict.has(g_move):
			return cdict[g_move]
	return {}



static func is_combo_extender(cid: StringName, g_move: StringName) -> bool:
	return COMBO_EXTENDER_DIR.get(cid, &"") == g_move

const KINETIC_GRABS := {
	&"julius_caesar": {
		&"grab_ground": {"mode": &"pincer_converge", "fx": "res://assets/sprites/fx/caesar_legionary_frames.tres", "add": false, "scale": 1.85, "color": Color(1.00, 0.84, 0.30), "zoom": 0.10, "impact": 11},
		&"grab_forward": {"mode": &"charge_dash", "fx": "res://assets/sprites/fx/caesar_testudo_shield_fx_frames.tres", "add": false, "scale": 1.95, "color": Color(1.00, 0.78, 0.28), "zoom": 0.09, "impact": 11},
		&"grab_back": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(1.00, 0.84, 0.32), "zoom": 0.06, "vfx": "impact_ring"},
		&"grab_low": {"mode": &"sky_drop", "fx": "res://assets/sprites/fx/leonidas_single_spear_frames.tres", "add": true, "scale": 1.85, "color": Color(1.00, 0.80, 0.28), "zoom": 0.08, "count": 3, "rot_deg": 72.0},
		&"grab_air": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(1.00, 0.86, 0.34), "zoom": 0.09, "vfx": "floor_crack"},
	},
	&"leonidas": {
		&"grab_ground": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(1.00, 0.36, 0.22), "zoom": 0.10, "vfx": "dash_dust"},
		&"grab_forward": {"mode": &"charge_dash", "fx": "res://assets/sprites/fx/leonidas_phalanx_spears_frames.tres", "add": false, "scale": 1.88, "color": Color(1.00, 0.78, 0.25), "zoom": 0.09, "impact": 11},
		&"grab_back": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(0.98, 0.42, 0.24), "zoom": 0.06, "vfx": "impact_ring"},
		&"grab_low": {"mode": &"floor_erupt", "fx": "res://assets/sprites/fx/leonidas_single_spear_frames.tres", "add": true, "scale": 1.95, "color": Color(1.00, 0.74, 0.24), "zoom": 0.08, "rot_deg": -90.0},
		&"grab_air": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(1.00, 0.80, 0.28), "zoom": 0.09, "vfx": "floor_crack"},
	},
	&"ragnar": {
		&"grab_ground": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(1.00, 0.46, 0.18), "zoom": 0.10, "vfx": "floor_crack"},
		&"grab_forward": {"mode": &"charge_dash", "fx": "res://assets/sprites/fx/ragnar_berserker_fang_fx_frames.tres", "add": true, "scale": 1.95, "color": Color(1.00, 0.44, 0.16), "zoom": 0.09, "impact": 11},
		&"grab_back": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(1.00, 0.54, 0.22), "zoom": 0.08, "vfx": "impact_ring"},
		&"grab_low": {"mode": &"boomerang", "fx": "res://assets/sprites/fx/ragnar_axe_spin_frames.tres", "add": false, "scale": 1.85, "color": Color(1.00, 0.44, 0.16), "zoom": 0.09, "spin_dps": 880.0},
		&"grab_air": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(1.00, 0.52, 0.20), "zoom": 0.10, "vfx": "floor_crack"},
	},
	&"musashi": {
		&"grab_ground": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(0.76, 0.94, 1.00), "zoom": 0.07, "vfx": "slash_flash"},
		&"grab_forward": {"mode": &"beam_strike", "fx": "res://assets/sprites/fx/musashi_slash_frames.tres", "add": true, "scale": 2.05, "color": Color(0.72, 0.92, 1.00), "zoom": 0.08, "speed": 360.0},
		&"grab_back": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(0.74, 0.94, 1.00), "zoom": 0.06, "vfx": "impact_ring"},
		&"grab_low": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(0.68, 0.90, 1.00), "zoom": 0.08, "vfx": "floor_crack"},
		&"grab_air": {"mode": &"beam_strike", "fx": "res://assets/sprites/fx/musashi_ink_cross_fx_frames.tres", "add": true, "scale": 2.05, "color": Color(0.76, 0.96, 1.00), "zoom": 0.09, "speed": 260.0},
	},
	&"lapu_lapu": {
		&"grab_ground": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(0.28, 0.96, 0.90), "zoom": 0.08, "vfx": "impact_ring"},
		&"grab_forward": {"mode": &"charge_dash", "fx": "res://assets/sprites/fx/lapulapu_arc_frames.tres", "add": true, "scale": 1.95, "color": Color(0.30, 0.98, 0.92), "zoom": 0.08, "impact": 11},
		&"grab_back": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(0.28, 0.96, 0.90), "zoom": 0.06, "vfx": "dash_dust"},
		&"grab_low": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(0.32, 0.98, 0.92), "zoom": 0.08, "vfx": "floor_crack"},
		&"grab_air": {"mode": &"floor_erupt", "fx": "res://assets/sprites/fx/lapulapu_tidal_fang_fx_frames.tres", "add": true, "scale": 2.00, "color": Color(0.28, 0.98, 0.92), "zoom": 0.09},
	},
	&"crazy_horse": {
		&"grab_ground": {"mode": &"charge_dash", "fx": "res://assets/sprites/fx/crazyhorse_spirit_charge_frames.tres", "add": true, "scale": 2.05, "color": Color(1.00, 0.72, 0.30), "zoom": 0.10, "impact": 11},
		&"grab_forward": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(1.00, 0.70, 0.28), "zoom": 0.09, "vfx": "dash_dust"},
		&"grab_back": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(1.00, 0.76, 0.36), "zoom": 0.06, "vfx": "impact_ring"},
		&"grab_low": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(1.00, 0.66, 0.26), "zoom": 0.09, "vfx": "floor_crack"},
		&"grab_air": {"mode": &"sky_drop", "fx": "res://assets/sprites/fx/crazyhorse_warhawk_fx_frames.tres", "add": true, "scale": 2.05, "color": Color(1.00, 0.74, 0.30), "zoom": 0.09},
	},
	&"simo_hayha": {
		&"grab_ground": {"mode": &"beam_strike", "fx": "res://assets/sprites/fx/simo_muzzle_flash_frames.tres", "add": true, "scale": 1.95, "color": Color(0.86, 0.96, 1.00), "zoom": 0.08, "speed": 380.0},
		&"grab_forward": {"mode": &"charge_dash", "fx": "res://assets/sprites/fx/simo_smg_burst_frames.tres", "add": true, "scale": 1.85, "color": Color(0.84, 0.96, 1.00), "zoom": 0.07, "impact": 10},
		&"grab_back": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(0.84, 0.96, 1.00), "zoom": 0.06, "vfx": "dash_dust"},
		&"grab_low": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(0.82, 0.96, 1.00), "zoom": 0.08, "vfx": "floor_crack"},
		&"grab_air": {"mode": &"beam_strike", "fx": "res://assets/sprites/fx/simo_tracer_frames.tres", "add": true, "scale": 1.85, "color": Color(0.86, 0.98, 1.00), "zoom": 0.07, "speed": 420.0},
	},
	&"nai_khanom_tom": {
		&"grab_ground": {"mode": &"floor_erupt", "fx": "res://assets/sprites/fx/naikhanomtom_tiger_aura_frames.tres", "add": true, "scale": 2.00, "color": Color(1.00, 0.78, 0.22), "zoom": 0.09},
		&"grab_forward": {"mode": &"charge_dash", "fx": "res://assets/sprites/fx/tom_knee_flame_fx_frames.tres", "add": true, "scale": 1.95, "color": Color(1.00, 0.74, 0.20), "zoom": 0.08, "impact": 10},
		&"grab_back": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(1.00, 0.78, 0.24), "zoom": 0.06, "vfx": "impact_ring"},
		&"grab_low": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(1.00, 0.72, 0.18), "zoom": 0.08, "vfx": "floor_crack"},
		&"grab_air": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(1.00, 0.80, 0.26), "zoom": 0.08, "vfx": "slash_flash"},
	},
	&"zeus": {
		&"grab_ground": {"mode": &"sky_drop", "fx": "res://assets/sprites/fx/zeus_sky_bolt_frames.tres", "add": true, "scale": 2.05, "color": Color(1.00, 0.90, 0.30), "zoom": 0.10},
		&"grab_forward": {"mode": &"charge_dash", "fx": "res://assets/sprites/fx/zeus_bolt_flight_frames.tres", "add": true, "scale": 1.95, "color": Color(1.00, 0.90, 0.32), "zoom": 0.09, "impact": 10},
		&"grab_back": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(1.00, 0.92, 0.36), "zoom": 0.07, "vfx": "impact_ring"},
		&"grab_low": {"mode": &"floor_erupt", "fx": "res://assets/sprites/fx/zeus_ground_electricity_frames.tres", "add": true, "scale": 1.95, "color": Color(1.00, 0.88, 0.28), "zoom": 0.09},
		&"grab_air": {"mode": &"beam_strike", "fx": "res://assets/sprites/fx/zeus_lightning_burst_frames.tres", "add": true, "scale": 2.10, "color": Color(1.00, 0.92, 0.34), "zoom": 0.09, "speed": 380.0},
	},
	&"thor": {
		&"grab_ground": {"mode": &"sky_drop", "fx": "res://assets/sprites/fx/thor_bifrost_pillar_fx_frames.tres", "add": true, "scale": 2.10, "color": Color(0.28, 0.86, 1.00), "zoom": 0.10},
		&"grab_forward": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(0.28, 0.86, 1.00), "zoom": 0.09, "vfx": "dash_dust"},
		&"grab_back": {"mode": &"boomerang", "fx": "res://assets/sprites/fx/thor_hammer_spin_frames.tres", "add": false, "scale": 1.85, "color": Color(0.28, 0.86, 1.00), "zoom": 0.08, "spin_dps": 920.0},
		&"grab_low": {"mode": &"floor_erupt", "fx": "res://assets/sprites/fx/thor_shockwave_frames.tres", "add": true, "scale": 2.05, "color": Color(0.28, 0.86, 1.00), "zoom": 0.10},
		&"grab_air": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(0.28, 0.86, 1.00), "zoom": 0.09, "vfx": "floor_crack"},
	},
	&"susanoo": {
		&"grab_ground": {"mode": &"floor_erupt", "fx": "res://assets/sprites/fx/susanoo_serpent_wave_frames.tres", "add": true, "scale": 1.95, "color": Color(0.34, 0.90, 1.00), "zoom": 0.09},
		&"grab_forward": {"mode": &"charge_dash", "fx": "res://assets/sprites/fx/susanoo_sword_wave_frames.tres", "add": true, "scale": 1.95, "color": Color(0.36, 0.92, 1.00), "zoom": 0.08, "impact": 11},
		&"grab_back": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(0.34, 0.90, 1.00), "zoom": 0.07, "vfx": "impact_ring"},
		&"grab_low": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(0.30, 0.88, 1.00), "zoom": 0.08, "vfx": "floor_crack"},
		&"grab_air": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(0.38, 0.94, 1.00), "zoom": 0.08, "vfx": "slash_flash"},
	},
	&"anubis": {
		&"grab_ground": {"mode": &"sky_drop", "fx": "res://assets/sprites/fx/anubis_scale_glyph_frames.tres", "add": true, "scale": 1.85, "color": Color(0.78, 0.42, 1.00), "zoom": 0.08},
		&"grab_forward": {"mode": &"floor_erupt", "fx": "res://assets/sprites/fx/anubis_spirit_hand_frames.tres", "add": false, "scale": 1.90, "color": Color(0.76, 0.40, 1.00), "zoom": 0.08, "count": 2},
		&"grab_back": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(0.80, 0.46, 1.00), "zoom": 0.07, "vfx": "impact_ring"},
		&"grab_low": {"mode": &"floor_erupt", "fx": "res://assets/sprites/fx/anubis_sarcophagus_fx_frames.tres", "add": false, "scale": 1.95, "color": Color(0.76, 0.40, 1.00), "zoom": 0.09},
		&"grab_air": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(0.82, 0.48, 1.00), "zoom": 0.08, "vfx": "slash_flash"},
	},
	&"magellan": {
		&"grab_ground": {"mode": &"beam_strike", "fx": "res://assets/sprites/fx/magellan_flintlock_gold_fx_frames.tres", "add": true, "scale": 1.48, "color": Color(1.00, 0.76, 0.26), "zoom": 0.07, "speed": 340.0},
		&"grab_forward": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(1.00, 0.76, 0.26), "zoom": 0.07, "vfx": "dash_dust"},
		&"grab_back": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(1.00, 0.76, 0.26), "zoom": 0.06, "vfx": "impact_ring"},
		&"grab_low": {"mode": &"floor_erupt", "fx": "res://assets/sprites/fx/magellan_flintlock_gold_fx_frames.tres", "add": true, "scale": 1.42, "color": Color(1.00, 0.76, 0.26), "zoom": 0.07},
		&"grab_air": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(1.00, 0.76, 0.26), "zoom": 0.07, "vfx": "slash_flash"},
	},
	&"genghis_khan": {
		&"grab_ground": {"mode": &"floor_erupt", "fx": "res://assets/sprites/fx/genghis_saber_cleave_fx_frames.tres", "add": true, "scale": 1.50, "color": Color(1.00, 0.48, 0.18), "zoom": 0.08},
		&"grab_forward": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(1.00, 0.54, 0.20), "zoom": 0.07, "vfx": "dash_dust"},
		&"grab_back": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(1.00, 0.54, 0.20), "zoom": 0.06, "vfx": "impact_ring"},
		&"grab_low": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(1.00, 0.48, 0.18), "zoom": 0.07, "vfx": "floor_crack"},
		&"grab_air": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(1.00, 0.56, 0.22), "zoom": 0.07, "vfx": "slash_flash"},
	},
	&"sun_tzu": {
		&"grab_ground": {"mode": &"floor_erupt", "fx": "res://assets/sprites/fx/suntzu_jade_seal_fx_frames.tres", "add": false, "scale": 1.05, "color": Color(0.28, 0.88, 0.56), "zoom": 0.05},
		&"grab_forward": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(0.28, 0.88, 0.56), "zoom": 0.05, "vfx": "dash_dust"},
		&"grab_back": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(0.28, 0.88, 0.56), "zoom": 0.06, "vfx": "impact_ring"},
		&"grab_low": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(0.26, 0.86, 0.54), "zoom": 0.06, "vfx": "floor_crack"},
		&"grab_air": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(0.30, 0.90, 0.58), "zoom": 0.06, "vfx": "slash_flash"},
	},
	&"jack_the_ripper": {
		&"grab_ground": {"mode": &"blink_ghost", "fx": "res://assets/sprites/fx/jack_crimson_blade_fx_frames.tres", "add": false, "scale": 1.48, "color": Color(0.95, 0.22, 0.34), "zoom": 0.07},
		&"grab_forward": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(0.95, 0.22, 0.34), "zoom": 0.07, "vfx": "slash_flash"},
		&"grab_back": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(0.92, 0.22, 0.34), "zoom": 0.06, "vfx": "impact_ring"},
		&"grab_low": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(0.95, 0.22, 0.34), "zoom": 0.07, "vfx": "floor_crack"},
		&"grab_air": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(0.98, 0.26, 0.38), "zoom": 0.07, "vfx": "slash_flash"},
	},
	&"joan_of_arc": {
		&"grab_ground": {"mode": &"floor_erupt", "fx": "res://assets/sprites/fx/joan_radiant_blade_fx_frames.tres", "add": true, "scale": 1.48, "color": Color(1.00, 0.90, 0.48), "zoom": 0.07, "on_attacker": true},
		&"grab_forward": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(1.00, 0.90, 0.48), "zoom": 0.07, "vfx": "dash_dust"},
		&"grab_back": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(1.00, 0.90, 0.48), "zoom": 0.06, "vfx": "impact_ring"},
		&"grab_low": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(1.00, 0.90, 0.48), "zoom": 0.07, "vfx": "floor_crack"},
		&"grab_air": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(1.00, 0.90, 0.48), "zoom": 0.07, "vfx": "slash_flash"},
	},
	&"wojtek": {
		&"grab_ground": {"mode": &"floor_erupt", "fx": "res://assets/sprites/fx/wojtek_maul_claw_fx_frames.tres", "add": false, "scale": 1.50, "color": Color(0.96, 0.74, 0.24), "zoom": 0.07},
		&"grab_forward": {"mode": &"charge_dash", "fx": "res://assets/sprites/fx/wojtek_shell_proj_fx_frames.tres", "add": false, "scale": 1.45, "color": Color(0.96, 0.74, 0.24), "zoom": 0.08, "impact": 10},
		&"grab_back": {"mode": &"orbit_swirl", "fx": "res://assets/sprites/fx/wojtek_maul_claw_fx_frames.tres", "add": true, "scale": 1.32, "color": Color(0.96, 0.74, 0.24), "zoom": 0.07},
		&"grab_low": {"mode": &"sky_drop", "fx": "res://assets/sprites/fx/wojtek_artillery_blast_fx_frames.tres", "add": false, "scale": 1.55, "color": Color(0.96, 0.74, 0.24), "zoom": 0.08},
		&"grab_air": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(1.00, 0.62, 0.20), "zoom": 0.08, "vfx": "slash_flash"},
	},
	&"poseidon": {
		&"grab_ground": {"mode": &"floor_erupt", "fx": "res://assets/sprites/fx/exp_poseidon_geyser_frames.tres", "add": true, "scale": 1.62, "color": Color(0.24, 0.84, 1.00), "zoom": 0.08},
		&"grab_forward": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(0.26, 0.86, 1.00), "zoom": 0.07, "vfx": "dash_dust"},
		&"grab_back": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(0.24, 0.84, 1.00), "zoom": 0.06, "vfx": "impact_ring"},
		&"grab_low": {"mode": &"floor_erupt", "fx": "res://assets/sprites/fx/poseidon_trident_surge_fx_frames.tres", "add": true, "scale": 1.58, "color": Color(0.22, 0.80, 0.98), "zoom": 0.08},
		&"grab_air": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(0.28, 0.88, 1.00), "zoom": 0.07, "vfx": "slash_flash"},
	},
	&"dev_king": {
		&"grab_ground": {"mode": &"floor_erupt", "fx": "res://assets/sprites/fx/dev_king_uppercut_fx_frames.tres", "add": true, "scale": 1.85, "color": Color(1.00, 0.78, 0.24), "zoom": 0.09},
		&"grab_forward": {"mode": &"charge_dash", "fx": "res://assets/sprites/fx/dev_king_haymaker_wave_frames.tres", "add": true, "scale": 1.95, "color": Color(1.00, 0.76, 0.22), "zoom": 0.09, "impact": 10},
		&"grab_back": {"mode": &"floor_erupt", "fx": "res://assets/sprites/fx/dev_king_slip_counter_fx_frames.tres", "add": true, "scale": 1.65, "color": Color(1.00, 0.80, 0.26), "zoom": 0.07},
		&"grab_low": {"mode": &"floor_erupt", "fx": "res://assets/sprites/fx/dev_king_uppercut_fx_frames.tres", "add": true, "scale": 1.75, "color": Color(1.00, 0.74, 0.20), "zoom": 0.08},
		&"grab_air": {"mode": &"floor_erupt", "fx": "res://assets/sprites/fx/dev_king_hammer_impact_fx_frames.tres", "add": true, "scale": 1.85, "color": Color(1.00, 0.80, 0.26), "zoom": 0.09},
	},
	&"dev_kharl": {
		&"grab_ground": {"mode": &"beam_strike", "fx": "res://assets/sprites/fx/dev_kharl_topspin_whip_fx_frames.tres", "fx2": "res://assets/sprites/fx/dev_kharl_impact_burst_fx_frames.tres", "add": false, "scale": 1.12, "color": Color(1.00, 0.44, 0.14), "zoom": 0.08, "speed": 140.0},
		&"grab_forward": {"mode": &"charge_dash", "fx": "res://assets/sprites/fx/dev_kharl_topspin_whip_fx_frames.tres", "add": false, "scale": 1.18, "color": Color(1.00, 0.44, 0.14), "zoom": 0.09, "impact": 11},
		&"grab_back": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(1.00, 0.44, 0.14), "zoom": 0.07, "vfx": "impact_ring"},
		&"grab_low": {"mode": &"floor_erupt", "fx": "res://assets/sprites/fx/dev_kharl_court_shock_fx_frames.tres", "add": false, "scale": 1.18, "color": Color(1.00, 0.44, 0.14), "zoom": 0.09},
		&"grab_air": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(1.00, 0.44, 0.14), "zoom": 0.09, "vfx": "floor_crack"},
	},
	&"dev_jenny": {
		&"grab_ground": {"mode": &"blink_ghost", "fx": "res://assets/sprites/fx/dev_jenny_feather_burst_frames.tres", "add": false, "scale": 1.24, "color": Color(0.22, 0.88, 1.00), "zoom": 0.07},
		&"grab_forward": {"mode": &"charge_dash", "fx": "res://assets/sprites/fx/dev_jenny_sonic_cone_frames.tres", "add": false, "scale": 1.26, "color": Color(0.22, 0.88, 1.00), "zoom": 0.08, "impact": 10},
		&"grab_back": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(0.22, 0.88, 1.00), "zoom": 0.07, "vfx": "impact_ring"},
		&"grab_low": {"mode": &"floor_erupt", "fx": "res://assets/sprites/fx/dev_jenny_court_grid_frames.tres", "add": false, "scale": 1.22, "color": Color(0.22, 0.88, 1.00), "zoom": 0.08},
		&"grab_air": {"mode": &"beam_strike", "fx": "res://assets/sprites/fx/dev_jenny_sonic_cone_frames.tres", "fx2": "res://assets/sprites/fx/dev_jenny_feather_burst_frames.tres", "add": false, "scale": 1.18, "color": Color(0.22, 0.88, 1.00), "zoom": 0.08, "speed": 180.0},
	},
	&"dev_hans": {
		&"grab_ground": {"mode": &"floor_erupt", "fx": "res://assets/sprites/fx/dev_hans_flex_shockwave_frames.tres", "add": true, "scale": 1.35, "color": Color(1.00, 0.86, 0.36), "zoom": 0.09, "alpha": 0.58},
		&"grab_forward": {"mode": &"charge_dash", "fx": "res://assets/sprites/fx/dev_hans_flex_shockwave_frames.tres", "add": true, "scale": 1.55, "color": Color(1.00, 0.84, 0.34), "zoom": 0.09, "impact": 11, "alpha": 0.68},
		&"grab_back": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(1.00, 0.86, 0.36), "zoom": 0.07, "vfx": "impact_ring"},
		&"grab_low": {"mode": &"floor_erupt", "fx": "res://assets/sprites/fx/dev_hans_olympia_pillar_frames.tres", "add": true, "scale": 1.30, "color": Color(1.00, 0.84, 0.32), "zoom": 0.10, "alpha": 0.52},
		&"grab_air": {"mode": &"pure_impact", "fx": "", "add": true, "scale": 1.00, "color": Color(1.00, 0.88, 0.38), "zoom": 0.09, "vfx": "floor_crack"},
	},
	&"dev_kei": {
		&"grab_ground": {"mode": &"floor_erupt", "fx": "res://assets/sprites/fx/kei_ground_eruption_frames.tres", "add": true, "scale": 2.00, "color": Color(0.86, 0.32, 1.00), "zoom": 0.10},
		&"grab_forward": {"mode": &"charge_dash", "fx": "res://assets/sprites/fx/kei_barrage_fx_frames.tres", "add": true, "scale": 1.95, "color": Color(0.88, 0.34, 1.00), "zoom": 0.09, "impact": 10},
		&"grab_back": {"mode": &"blink_ghost", "fx": "res://assets/sprites/fx/kei_impact_frames.tres", "add": true, "scale": 1.85, "color": Color(0.86, 0.30, 1.00), "zoom": 0.08},
		&"grab_low": {"mode": &"sky_drop", "fx": "res://assets/sprites/fx/kei_explosion_frames.tres", "add": true, "scale": 2.05, "color": Color(0.90, 0.34, 1.00), "zoom": 0.10},
		&"grab_air": {"mode": &"pincer_converge", "fx": "res://assets/sprites/fx/kei_nuke_frames.tres", "add": true, "scale": 1.85, "color": Color(0.88, 0.36, 1.00), "zoom": 0.09, "impact": 10},
	},
}


static func get_kinetic(cid: StringName, g_move: StringName) -> Dictionary:
	if KINETIC_GRABS.has(cid):
		var cm: Dictionary = KINETIC_GRABS[cid]
		if cm.has(g_move):
			return cm[g_move]
	return {}
