extends Node
## Autoload (GDD Figure 5): game mode, warrior picks, Arcade ladder step,
## continues and score. It decides which screen Main shows next and starts
## each match (GDD Section 8.5).

signal screen_requested(screen: StringName)
signal match_started(stage: StringName, p1: WarriorData, opponent: WarriorData)
signal run_completed(score: int)
signal game_over
signal dual_keyboard_changed(active: bool)
signal controls_changed

const DUAL_KB_PORT := 47291
const DUAL_KB_CFG_PORT := 47292
const DUAL_KB_TIMEOUT := 1.5
const DUAL_KB_BITS := [
	&"left", &"right", &"jump", &"crouch",
	&"light", &"heavy", &"seize", &"block", &"ultimate", &"tag",
	&"skill_macro", &"burst_macro",
]

const ARCADE := 0
const VERSUS := 1
const GOD_RUSH := 2
const SURVIVAL := 3
const TRAINING := 4
const TAG_TEAM := 5
const TOURNAMENT := 6

## Modes where the MYTHIC GODS row exists on character select (and where gods can be played).
## Arcade / God Rush / Survival are CPU ladders: no gods row there.
const GOD_SELECT_MODES := [VERSUS, TAG_TEAM, TRAINING]
const DEV_SELECT_MODES := [VERSUS, TAG_TEAM]
const DEV_PATHS := [
	"res://data/warriors/dev_king.tres",
	"res://data/warriors/dev_kharl.tres",
	"res://data/warriors/dev_jenny.tres",
	"res://data/warriors/dev_hans.tres",
	"res://data/warriors/dev_kei.tres",
]

const GOD_RUSH_ORDER := [&"anubis", &"susanoo", &"poseidon", &"thor", &"zeus"]

const ROSTER_PATHS := [
	"res://data/warriors/leonidas.tres",
	"res://data/warriors/julius_caesar.tres",
	"res://data/warriors/ragnar.tres",
	"res://data/warriors/musashi.tres",
	"res://data/warriors/lapu_lapu.tres",
	"res://data/warriors/crazy_horse.tres",
	"res://data/warriors/simo_hayha.tres",
	"res://data/warriors/nai_khanom_tom.tres",
	"res://data/warriors/magellan.tres",
	"res://data/warriors/genghis_khan.tres",
	"res://data/warriors/sun_tzu.tres",
	"res://data/warriors/jack_the_ripper.tres",
	"res://data/warriors/joan_of_arc.tres",
	"res://data/warriors/wojtek.tres",
	"res://data/warriors/zeus.tres",
	"res://data/warriors/thor.tres",
	"res://data/warriors/susanoo.tres",
	"res://data/warriors/anubis.tres",
	"res://data/warriors/poseidon.tres",
]
const BOSS_PATHS := [
	"res://data/warriors/zeus.tres",
	"res://data/warriors/thor.tres",
	"res://data/warriors/susanoo.tres",
	"res://data/warriors/anubis.tres",
	"res://data/warriors/poseidon.tres",
]
const ZEUS_PATH := "res://data/warriors/zeus.tres"

## The eight-match Arcade gauntlet:
## 5 random mortal champions -> 2 random God Sub-Bosses (weaker than Zeus) -> Zeus (Final Big Boss)!
const LADDER := [
	{"tier": "res://data/cpu_tiers/tier_1.tres", "stage": &"ancient_arena"},
	{"tier": "res://data/cpu_tiers/tier_2.tres", "stage": &"ancient_arena"},
	{"tier": "res://data/cpu_tiers/tier_3_soft.tres", "stage": &"battlefield"},
	{"tier": "res://data/cpu_tiers/tier_3.tres", "stage": &"battlefield"},
	{"tier": "res://data/cpu_tiers/tier_4.tres", "stage": &"battlefield"},
	{"tier": "res://data/cpu_tiers/sub_boss_1.tres", "stage": &"mythic_summit"},
	{"tier": "res://data/cpu_tiers/sub_boss_2.tres", "stage": &"mythic_summit"},
	{"tier": "res://data/cpu_tiers/boss.tres", "stage": &"mythic_summit"},
]

const STAGES := {
	&"ancient_arena": {"name": "Ancient Arena", "scene": "res://scenes/stages/stage_1_ancient_arena.tscn"},
	&"battlefield": {"name": "Battlefield", "scene": "res://scenes/stages/stage_2_battlefield.tscn"},
	&"mythic_summit": {"name": "Mythic Summit", "scene": "res://scenes/stages/stage_3_mythic_summit.tscn"},
	&"mactan_shore": {"name": "Mactan Shoreline", "scene": "res://scenes/stages/stage_mactan_shore.tscn"},
	&"winter_forest": {"name": "Karelian Snowfields", "scene": "res://scenes/stages/stage_winter_forest.tscn"},
	&"viking_fjord": {"name": "Kattegat Fjord", "scene": "res://scenes/stages/stage_viking_fjord.tscn"},
	&"kyoto_shrine": {"name": "Ganryujima Shrine", "scene": "res://scenes/stages/stage_kyoto_shrine.tscn"},
	&"great_plains": {"name": "Black Hills Plains", "scene": "res://scenes/stages/stage_great_plains.tscn"},
	&"ayutthaya_ring": {"name": "Ayutthaya Temple Ring", "scene": "res://scenes/stages/stage_ayutthaya_ring.tscn"},
	&"duat_temple": {"name": "Halls of Duat", "scene": "res://scenes/stages/stage_duat_temple.tscn"},
	&"thermopylae_pass": {"name": "Thermopylae Pass", "scene": "res://scenes/stages/stage_thermopylae_pass.tscn"},
	&"magellan_strait": {"name": "Strait of Magellan", "scene": "res://scenes/stages/stage_magellan_strait.tscn"},
	&"mongol_steppe": {"name": "Mongol Steppe", "scene": "res://scenes/stages/stage_mongol_steppe.tscn"},
	&"wu_pavilion": {"name": "Wu War Pavilion", "scene": "res://scenes/stages/stage_wu_pavilion.tscn"},
	&"whitechapel_alley": {"name": "Whitechapel Alley", "scene": "res://scenes/stages/stage_whitechapel_alley.tscn"},
	&"orleans_ramparts": {"name": "Orleans Ramparts", "scene": "res://scenes/stages/stage_orleans_ramparts.tscn"},
	&"monte_cassino": {"name": "Monte Cassino", "scene": "res://scenes/stages/stage_monte_cassino.tscn"},
	&"sunken_atlantis": {"name": "Sunken Atlantis", "scene": "res://scenes/stages/stage_sunken_atlantis.tscn"},
	&"asgard_bifrost": {"name": "Asgard Bifrost", "scene": "res://scenes/stages/stage_asgard_bifrost.tscn"},
	&"takamagahara_storm": {"name": "Takamagahara Storm", "scene": "res://scenes/stages/stage_takamagahara_storm.tscn"},
}
const STAGE_ORDER := [
	&"ancient_arena",
	&"battlefield",
	&"mythic_summit",
	&"mactan_shore",
	&"winter_forest",
	&"viking_fjord",
	&"kyoto_shrine",
	&"great_plains",
	&"ayutthaya_ring",
	&"duat_temple",
	&"thermopylae_pass",
	&"magellan_strait",
	&"mongol_steppe",
	&"wu_pavilion",
	&"whitechapel_alley",
	&"orleans_ramparts",
	&"monte_cassino",
	&"sunken_atlantis",
	&"asgard_bifrost",
	&"takamagahara_storm",
]
const CHAMPION_HOME_STAGE := {
	&"leonidas": &"thermopylae_pass",
	&"julius_caesar": &"ancient_arena",
	&"ragnar": &"viking_fjord",
	&"musashi": &"kyoto_shrine",
	&"lapu_lapu": &"mactan_shore",
	&"crazy_horse": &"great_plains",
	&"simo_hayha": &"winter_forest",
	&"nai_khanom_tom": &"ayutthaya_ring",
	&"magellan": &"magellan_strait",
	&"genghis_khan": &"mongol_steppe",
	&"sun_tzu": &"wu_pavilion",
	&"jack_the_ripper": &"whitechapel_alley",
	&"joan_of_arc": &"orleans_ramparts",
	&"wojtek": &"monte_cassino",
	&"zeus": &"mythic_summit",
	&"thor": &"asgard_bifrost",
	&"susanoo": &"takamagahara_storm",
	&"anubis": &"duat_temple",
	&"poseidon": &"sunken_atlantis",
}
const PROGRESS_SAVE_PATH := "user://gunarok_progress.cfg"
const CONTROLS_SAVE_PATH := "user://controls.cfg"
const CONTROL_ACTIONS := [
	&"left", &"right", &"jump", &"crouch",
	&"light", &"heavy", &"seize", &"ultimate",
	&"tag", &"skill_macro", &"burst_macro",
]
const DEFAULT_KB_BINDS := {
	1: {
		&"left": KEY_A, &"right": KEY_D, &"jump": KEY_W, &"crouch": KEY_S,
		&"light": KEY_U, &"heavy": KEY_I, &"seize": KEY_O, &"ultimate": KEY_P,
		&"tag": KEY_Q, &"skill_macro": KEY_J, &"burst_macro": KEY_SPACE,
	},
	2: {
		&"left": KEY_LEFT, &"right": KEY_RIGHT, &"jump": KEY_UP, &"crouch": KEY_DOWN,
		&"light": KEY_K, &"heavy": KEY_L, &"seize": KEY_SEMICOLON, &"ultimate": KEY_ENTER,
		&"tag": KEY_BACKSLASH, &"skill_macro": KEY_APOSTROPHE, &"burst_macro": KEY_SLASH,
	},
}
const DEFAULT_JOY_BINDS := {
	&"left": "btn:13", &"right": "btn:14", &"jump": "btn:11", &"crouch": "btn:12",
	&"light": "btn:2", &"heavy": "btn:3", &"seize": "btn:1", &"ultimate": "axis:5+",
	&"tag": "btn:9", &"skill_macro": "btn:10", &"burst_macro": "axis:4+",
}
var joy_assignments := [-1, -1] # -1 = Auto, -2 = Keyboard Only, >=0 = Joypad device id
var kb_binds: Dictionary = {1: {}, 2: {}}
var dual_kb_binds: Dictionary = {1: {}, 2: {}}
var _dual_kb_custom_p1 := false
var joy_binds: Dictionary = {1: {}, 2: {}}


var mode := ARCADE
var online_mode := false
var tournament_rounds_to_win := 4
var tournament_bans_per_player := 2
var tournament_banned_ids: Array[StringName] = []
var tournament_last_scores := [0, 0]
var tournament_swap_controls := false
var _net_instance: Node = null
var net: Node:
	get:
		return get_net()
var roster: Array[WarriorData] = []
var mortal_roster: Array[WarriorData] = []
var bosses: Array[WarriorData] = []
var dev_roster: Array[WarriorData] = []
## Secret code (0926 on character select): every god is playable for ONE game only. Never saved.
var cheat_gods_active := false
## Secret code ("Husshusshuss" in 2P Versus or 3v3 Tag Team): unlocks the 5 secret Dev Characters.
var cheat_dev_active := false
var unlocked_gods: Dictionary = {} # StringName -> true (persisted when defeated in Arcade)
var zeus: WarriorData
var picks: Array = [null, null]
var team_picks: Array = [[], []] # 3 WarriorData per side in 3v3 Tag Team mode
var versus_stage: StringName = &"ancient_arena"
var ladder_step := 0
var ladder_opponents: Array[WarriorData] = []
var continues := Balance.ARCADE_CONTINUES
var score := 0
var rounds_won_in_run := 0
var survival_streak := 0
var survival_best_streak := 0
var survival_carry_hp := -1.0
var god_rush_clears := 0
var arcade_high_score := 0
var arcade_cleared_champions: Dictionary = {}
var total_wins := 0
var total_matches := 0
var online_elo := 1000
var versus_p2_cpu := false
var versus_cpu_tier := 3 # 0..9 (LV.1..LV.10 PRO) for Versus & 3v3 Tag
var ladder_cpu_tier := -1 # -1 = AUTO ladder scaling, 0..9 = fixed LV.1..LV.10 PRO for Arcade/God Rush/Survival
var last_match_stats: Dictionary = {}
var last_replay: Dictionary = {}
var replay_playback := false
var training_dummy_mode := 0 # 0=STAND, 1=BLOCK ALL, 2=BLOCK 2ND, 3=AUTO JUMP, 4=AUTO TECH, 5=CPU FIGHT
var last_result: Dictionary = {}
var _tiers: Array[CpuTier] = []
var _versus_tiers: Array[CpuTier] = []
var _survival_rng := RandomNumberGenerator.new()
var _dual_kb_udp: PacketPeerUDP
var _dual_kb_cfg_udp: PacketPeerUDP
var _dual_kb_active := false
var _dual_kb_last_seen := -10.0
var _dual_kb_last_cfg_sync := -10.0
var _dual_kb_masks: Array[int] = [0, 0]
var _dual_kb_latched: Array[int] = [0, 0]
var _dual_kb_saw_release: Array[int] = [0, 0]
var _dual_kb_last_sampled: Array[int] = [0, 0]
var _dual_kb_repress: Array[int] = [0, 0]
var _dual_kb_seq := -1
var _dual_kb_saved_keys: Dictionary = {} # StringName -> Array[InputEvent]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = -100 # Poll dual-keyboard UDP BEFORE Match._physics_process() samples PlayerInput!
	_apply_default_keybinds()
	for dpath in DEV_PATHS:
		var dw := load(dpath) as WarriorData
		if dw != null:
			dev_roster.append(dw)
	for path in ROSTER_PATHS:
		var w := load(path) as WarriorData
		roster.append(w)
		if not w.is_boss:
			mortal_roster.append(w)
	for bpath in BOSS_PATHS:
		bosses.append(load(bpath) as WarriorData)
	zeus = load(ZEUS_PATH) as WarriorData
	for step in LADDER:
		var t := load(step["tier"]) as CpuTier
		_tiers.append(t)
		_versus_tiers.append(t)
	for extra_path in ["res://data/cpu_tiers/tier_9_master.tres", "res://data/cpu_tiers/tier_10_pro.tres"]:
		var et := load(extra_path) as CpuTier
		if et != null:
			_versus_tiers.append(et)
	_load_controls()
	_load_progress()
	_init_dual_keyboard_bridge()
	Input.joy_connection_changed.connect(_on_joy_connection_changed)


func _exit_tree() -> void:
	if _dual_kb_active:
		_set_dual_kb_active(false)
	if _dual_kb_udp != null:
		_dual_kb_udp.close()
		_dual_kb_udp = null
	if _dual_kb_cfg_udp != null:
		_dual_kb_cfg_udp.close()
		_dual_kb_cfg_udp = null


func _physics_process(_delta: float) -> void:
	_poll_dual_keyboard_udp()


func _process(_delta: float) -> void:
	_poll_dual_keyboard_udp()


func _poll_dual_keyboard_udp() -> void:
	if _dual_kb_udp == null:
		return
	var now := Time.get_ticks_msec() * 0.001
	while _dual_kb_udp.get_available_packet_count() > 0:
		var pkt: PackedByteArray = _dual_kb_udp.get_packet()
		if pkt.size() < 10:
			continue
		var is_v2 := pkt.size() >= 16 and pkt[0] == 71 and pkt[1] == 75 and pkt[2] == 50 and pkt[3] == 86 # "GK2V"
		var is_v1 := (not is_v2) and pkt[0] == 71 and pkt[1] == 75 and pkt[2] == 50 and pkt[3] == 75 # "GK2K"
		if not is_v2 and not is_v1:
			continue
		var p1_m := int(pkt[4]) | (int(pkt[5]) << 8)
		var p2_m := int(pkt[6]) | (int(pkt[7]) << 8)
		var flags := int(pkt[8]) | (int(pkt[9]) << 8)
		var p1_edge := 0
		var p2_edge := 0
		if is_v2:
			p1_edge = int(pkt[10]) | (int(pkt[11]) << 8)
			p2_edge = int(pkt[12]) | (int(pkt[13]) << 8)
			var seq := int(pkt[14]) | (int(pkt[15]) << 8)
			if _dual_kb_seq >= 0:
				var diff := (seq - _dual_kb_seq) & 0xFFFF
				if diff == 0 or diff >= 0x8000:
					continue # Ignore duplicate/out-of-order UDP packet
			_dual_kb_seq = seq
		if (flags & 1) != 0:
			_dual_kb_last_seen = now
			if not _dual_kb_active:
				_set_dual_kb_active(true)
			elif (now - _dual_kb_last_cfg_sync) >= 2.0:
				_sync_dual_kb_binds_to_bridge()
			_ingest_dual_kb_state(0, p1_m, p1_edge)
			_ingest_dual_kb_state(1, p2_m, p2_edge)
		else:
			_dual_kb_seq = -1
			if _dual_kb_active:
				_set_dual_kb_active(false)
	if _dual_kb_active and (now - _dual_kb_last_seen) > DUAL_KB_TIMEOUT:
		_dual_kb_seq = -1
		_set_dual_kb_active(false)


func _init_dual_keyboard_bridge() -> void:
	if OS.has_feature("web"):
		return
	_dual_kb_udp = PacketPeerUDP.new()
	var err := _dual_kb_udp.bind(DUAL_KB_PORT, "127.0.0.1")
	if err != OK:
		_dual_kb_udp.close()
		_dual_kb_udp = null
	_dual_kb_cfg_udp = PacketPeerUDP.new()
	_dual_kb_cfg_udp.set_dest_address("127.0.0.1", DUAL_KB_CFG_PORT)


func _godot_key_to_win_vk(kc: int) -> int:
	if kc >= KEY_A and kc <= KEY_Z:
		return kc # 0x41..0x5A exact match
	if kc >= KEY_0 and kc <= KEY_9:
		return kc # 0x30..0x39 exact match
	if kc >= KEY_F1 and kc <= KEY_F12:
		return 0x70 + (kc - KEY_F1)
	if kc >= KEY_KP_0 and kc <= KEY_KP_9:
		return 0x60 + (kc - KEY_KP_0)
	match kc:
		KEY_SPACE: return 0x20
		KEY_ENTER, KEY_KP_ENTER: return 0x0D
		KEY_TAB: return 0x09
		KEY_BACKSPACE: return 0x08
		KEY_SHIFT: return 0x10
		KEY_CTRL: return 0x11
		KEY_ALT: return 0x12
		KEY_CAPSLOCK: return 0x14
		KEY_LEFT: return 0x25
		KEY_UP: return 0x26
		KEY_RIGHT: return 0x27
		KEY_DOWN: return 0x28
		KEY_INSERT: return 0x2D
		KEY_DELETE: return 0x2E
		KEY_HOME: return 0x24
		KEY_END: return 0x23
		KEY_PAGEUP: return 0x21
		KEY_PAGEDOWN: return 0x22
		KEY_KP_MULTIPLY: return 0x6A
		KEY_KP_ADD: return 0x6B
		KEY_KP_SUBTRACT: return 0x6D
		KEY_KP_PERIOD: return 0x6E
		KEY_KP_DIVIDE: return 0x6F
		KEY_SEMICOLON: return 0xBA
		KEY_EQUAL: return 0xBB
		KEY_COMMA: return 0xBC
		KEY_MINUS: return 0xBD
		KEY_PERIOD: return 0xBE
		KEY_SLASH: return 0xBF
		KEY_QUOTELEFT: return 0xC0
		KEY_BRACKETLEFT: return 0xDB
		KEY_BACKSLASH: return 0xDC
		KEY_BRACKETRIGHT: return 0xDD
		KEY_APOSTROPHE: return 0xDE
		_: return 0


func _sync_dual_kb_binds_to_bridge() -> void:
	if _dual_kb_cfg_udp == null:
		return
	var pkt := PackedByteArray()
	pkt.resize(28)
	# Magic header "GK2B"
	pkt[0] = 71; pkt[1] = 75; pkt[2] = 50; pkt[3] = 66
	for side in 2:
		var p_map: Dictionary = dual_kb_binds.get(side + 1, DEFAULT_KB_BINDS[1])
		var base_off := 4 + side * 12
		for bit_i in DUAL_KB_BITS.size():
			var suf: StringName = DUAL_KB_BITS[bit_i]
			var kc := int(p_map.get(suf, 0))
			pkt[base_off + bit_i] = _godot_key_to_win_vk(kc) & 0xFF
	_dual_kb_cfg_udp.put_packet(pkt)
	_dual_kb_last_cfg_sync = Time.get_ticks_msec() * 0.001


func is_dual_kb_action_pressed(player_index: int, suffix: StringName) -> bool:
	if not _dual_kb_active:
		return false
	var side := clampi(player_index - 1, 0, 1)
	var bit_i := DUAL_KB_BITS.find(suffix)
	if bit_i < 0:
		return false
	return (int(_dual_kb_masks[side]) & (1 << bit_i)) != 0


func _set_dual_kb_active(active: bool) -> void:
	if active == _dual_kb_active:
		return
	if active:
		_dual_kb_saved_keys.clear()
		for side in 2:
			var prefix := "p1_" if side == 0 else "p2_"
			for suffix in DUAL_KB_BITS:
				var act := StringName(prefix + String(suffix))
				if not InputMap.has_action(act):
					continue
				var kept: Array[InputEvent] = []
				for ev in InputMap.action_get_events(act):
					if ev is InputEventKey:
						kept.append(ev)
				if not kept.is_empty():
					_dual_kb_saved_keys[act] = kept
					for kev in kept:
						InputMap.action_erase_event(act, kev)
		_dual_kb_masks = [0, 0]
		_dual_kb_latched = [0, 0]
		_dual_kb_saw_release = [0, 0]
		_dual_kb_last_sampled = [0, 0]
		_dual_kb_repress = [0, 0]
		_dual_kb_active = true
		_sync_dual_kb_binds_to_bridge()
		dual_keyboard_changed.emit(true)
	else:
		_apply_dual_kb_mask(0, 0)
		_apply_dual_kb_mask(1, 0)
		_dual_kb_latched = [0, 0]
		_dual_kb_saw_release = [0, 0]
		_dual_kb_last_sampled = [0, 0]
		_dual_kb_repress = [0, 0]
		for act_key in _dual_kb_saved_keys.keys():
			var act: StringName = act_key
			if not InputMap.has_action(act):
				continue
			var saved: Array = _dual_kb_saved_keys[act]
			for kev in saved:
				var ev := kev as InputEvent
				if ev != null and not InputMap.action_has_event(act, ev):
					InputMap.action_add_event(act, ev)
		_dual_kb_saved_keys.clear()
		_dual_kb_active = false
		dual_keyboard_changed.emit(false)


func _ingest_dual_kb_state(side: int, new_mask: int, edge_mask: int) -> void:
	var prev: int = _dual_kb_masks[side]
	var rising := (new_mask & ~prev) | edge_mask
	var falling := prev & ~new_mask
	if rising != 0:
		_dual_kb_latched[side] = int(_dual_kb_latched[side]) | rising
	if falling != 0:
		_dual_kb_saw_release[side] = int(_dual_kb_saw_release[side]) | falling
	if new_mask != prev:
		_apply_dual_kb_mask(side, new_mask)


func _apply_dual_kb_mask(side: int, new_mask: int) -> void:
	var prev: int = _dual_kb_masks[side]
	if new_mask == prev:
		return
	var changed := prev ^ new_mask
	_dual_kb_masks[side] = new_mask
	var prefix := "p1_" if side == 0 else "p2_"
	for bit_i in DUAL_KB_BITS.size():
		var bit := 1 << bit_i
		if (changed & bit) == 0:
			continue
		var act := StringName(prefix + String(DUAL_KB_BITS[bit_i]))
		if not InputMap.has_action(act):
			continue
		var pressed := (new_mask & bit) != 0
		var ev := InputEventAction.new()
		ev.action = act
		ev.pressed = pressed
		ev.strength = 1.0 if pressed else 0.0
		Input.parse_input_event(ev)


## Direct zero-lag 60 Hz match sampler for PlayerInput: guarantees no fast tap
## or rapid double-tap between physics ticks is EVER swallowed!
func consume_dual_kb_bits(player_index: int) -> int:
	if not _dual_kb_active:
		return 0
	var side := clampi(player_index - 1, 0, 1)
	var held: int = _dual_kb_masks[side]
	var latched: int = _dual_kb_latched[side]
	var saw_rel: int = _dual_kb_saw_release[side]
	var last_s: int = _dual_kb_last_sampled[side]
	var pending_repress: int = _dual_kb_repress[side]
	_dual_kb_latched[side] = 0
	_dual_kb_saw_release[side] = 0
	_dual_kb_repress[side] = 0

	# If a key was held on the previous physics tick, released AND repressed before THIS tick,
	# emit 0 on this tick and queue it for next tick so Fighter sees a clean 1 -> 0 -> 1 edge!
	var sub_frame_repress := last_s & saw_rel & latched
	var raw := (held | latched | pending_repress) & ~sub_frame_repress
	if sub_frame_repress != 0:
		_dual_kb_repress[side] = sub_frame_repress
	_dual_kb_last_sampled[side] = raw

	# Map bits 0..9 directly to InputSource flags and expand J (skill_macro) & SPACE (burst_macro):
	var out_bits := raw & 0x03FF
	if (raw & (1 << 10)) != 0:
		out_bits |= InputSource.LIGHT | InputSource.HEAVY
	if (raw & (1 << 11)) != 0:
		out_bits |= InputSource.LIGHT | InputSource.HEAVY | InputSource.SEIZE
	return out_bits


func is_dual_keyboard_active() -> bool:
	return _dual_kb_active


func _load_progress() -> void:
	unlocked_gods.clear()
	var cfg := ConfigFile.new()
	if cfg.load(PROGRESS_SAVE_PATH) != OK:
		return
	for b in bosses:
		if bool(cfg.get_value("unlocked_gods", String(b.id), false)):
			unlocked_gods[b.id] = true
	survival_best_streak = int(cfg.get_value("records", "survival_best_streak", 0))
	god_rush_clears = int(cfg.get_value("records", "god_rush_clears", 0))
	arcade_high_score = int(cfg.get_value("records", "arcade_high_score", 0))
	total_wins = int(cfg.get_value("records", "total_wins", 0))
	total_matches = int(cfg.get_value("records", "total_matches", 0))
	online_elo = int(cfg.get_value("records", "online_elo", 1000))
	arcade_cleared_champions.clear()
	for w in roster:
		if w != null and bool(cfg.get_value("arcade_clears", String(w.id), false)):
			arcade_cleared_champions[w.id] = true


func _save_progress() -> void:
	var cfg := ConfigFile.new()
	for b in bosses:
		cfg.set_value("unlocked_gods", String(b.id), unlocked_gods.has(b.id))
	cfg.set_value("records", "survival_best_streak", survival_best_streak)
	cfg.set_value("records", "god_rush_clears", god_rush_clears)
	cfg.set_value("records", "arcade_high_score", arcade_high_score)
	cfg.set_value("records", "total_wins", total_wins)
	cfg.set_value("records", "total_matches", total_matches)
	cfg.set_value("records", "online_elo", online_elo)
	for cid in arcade_cleared_champions:
		cfg.set_value("arcade_clears", String(cid), true)
	cfg.save(PROGRESS_SAVE_PATH)


func online_rank_name() -> String:
	if online_elo >= 1650: return "MYTHIC"
	if online_elo >= 1450: return "DIAMOND"
	if online_elo >= 1280: return "PLATINUM"
	if online_elo >= 1120: return "GOLD"
	if online_elo >= 980: return "SILVER"
	return "BRONZE"


func has_replay() -> bool:
	return not last_replay.is_empty() and (last_replay.get("bits1", PackedInt32Array()) as PackedInt32Array).size() > 30


func save_replay(data: Dictionary) -> void:
	last_replay = data


func start_last_replay() -> void:
	if not has_replay():
		return
	replay_playback = true
	online_mode = false
	mode = int(last_replay.get("mode", VERSUS))
	versus_stage = StringName(last_replay.get("stage", &"ancient_arena"))
	versus_p2_cpu = bool(last_replay.get("versus_p2_cpu", false))
	versus_cpu_tier = int(last_replay.get("versus_cpu_tier", 3))
	if last_replay.has("tournament_rounds_to_win"):
		tournament_rounds_to_win = clampi(int(last_replay.get("tournament_rounds_to_win", 2)), 2, 5)
	picks[0] = find_warrior_by_id(StringName(last_replay.get("p1", &"leonidas")))
	picks[1] = find_warrior_by_id(StringName(last_replay.get("p2", &"julius_caesar")))
	_load_match()


func stop_replay() -> void:
	replay_playback = false


## Enforces default keyboard + controller bindings and loads user://controls.cfg.
func _apply_default_keybinds() -> void:
	for p_idx in [1, 2]:
		var def_kb: Dictionary = DEFAULT_KB_BINDS[p_idx]
		kb_binds[p_idx] = def_kb.duplicate()
		dual_kb_binds[p_idx] = (DEFAULT_KB_BINDS[1] as Dictionary).duplicate()
		joy_binds[p_idx] = DEFAULT_JOY_BINDS.duplicate()
	_dual_kb_custom_p1 = false
	_sync_keyboard_input_map()
	if _dual_kb_active:
		_sync_dual_kb_binds_to_bridge()


func _sync_keyboard_input_map() -> void:
	for p_idx in [1, 2]:
		var prefix := "p%d_" % p_idx
		var p_map: Dictionary = kb_binds.get(p_idx, {})
		for suffix in CONTROL_ACTIONS:
			var action := StringName(prefix + String(suffix))
			if not InputMap.has_action(action):
				InputMap.add_action(action)
			var to_remove: Array[InputEvent] = []
			for ev in InputMap.action_get_events(action):
				if ev is InputEventKey or ev is InputEventJoypadButton or ev is InputEventJoypadMotion:
					to_remove.append(ev)
			for ev in to_remove:
				InputMap.action_erase_event(action, ev)
			var kc := int(p_map.get(suffix, 0))
			if kc > 0:
				var kev := InputEventKey.new()
				kev.keycode = KEY_NONE
				kev.physical_keycode = kc
				if _dual_kb_active and suffix in DUAL_KB_BITS:
					# Keep raw OS keys detached while Dual-Keyboard Bridge is active, saving updated bind for restore!
					_dual_kb_saved_keys[action] = [kev]
				else:
					InputMap.action_add_event(action, kev)
		var blk_act := StringName(prefix + "block")
		if InputMap.has_action(blk_act):
			var blk_rm: Array[InputEvent] = []
			for ev in InputMap.action_get_events(blk_act):
				if ev is InputEventJoypadButton or ev is InputEventJoypadMotion:
					blk_rm.append(ev)
			for ev in blk_rm:
				InputMap.action_erase_event(blk_act, ev)
	# Keep pause mapped to ESC + Start button on any pad
	if InputMap.has_action(&"pause"):
		var has_start := false
		for ev in InputMap.action_get_events(&"pause"):
			if ev is InputEventJoypadButton and (ev as InputEventJoypadButton).button_index == JOY_BUTTON_START:
				has_start = true
				break
		if not has_start:
			var jb := InputEventJoypadButton.new()
			jb.button_index = JOY_BUTTON_START
			InputMap.action_add_event(&"pause", jb)


func _on_joy_connection_changed(_device: int, _connected: bool) -> void:
	controls_changed.emit()


func joy_device_for_player(player_index: int) -> int:
	var pads := Input.get_connected_joypads()
	var pref: int = joy_assignments[clampi(player_index - 1, 0, 1)]
	if pref == -2:
		return -1
	if pref >= 0:
		return pref if pads.has(pref) else -1
	if pads.is_empty():
		return -1
	if player_index == 1:
		var p2_pref: int = joy_assignments[1]
		for d in pads:
			if d != p2_pref:
				return d
		return -1
	# Player 2 Auto: use second pad if >=2 connected (or if P1 is Keyboard-Only, use first pad!)
	var p1_dev := joy_device_for_player(1)
	for d in pads:
		if d != p1_dev:
			return d
	return -1


func is_joy_action_pressed(player_index: int, dev: int, suffix: StringName) -> bool:
	if dev < 0:
		return false
	var p_joy: Dictionary = joy_binds.get(player_index, DEFAULT_JOY_BINDS)
	var code := String(p_joy.get(suffix, ""))
	if code.is_empty():
		return false
	if code.begins_with("btn:"):
		var b_idx := int(code.substr(4))
		return Input.is_joy_button_pressed(dev, b_idx)
	if code.begins_with("axis:"):
		var body := code.substr(5)
		var sign_pos := body.ends_with("+")
		var ax_idx := int(body.substr(0, body.length() - 1))
		var val := Input.get_joy_axis(dev, ax_idx)
		return (val >= 0.45) if sign_pos else (val <= -0.45)
	return false


func joy_event_matches_action(player_index: int, event: InputEvent, suffix: StringName) -> bool:
	var dev := joy_device_for_player(player_index)
	if dev < 0 or event.device != dev:
		return false
	var p_joy: Dictionary = joy_binds.get(player_index, DEFAULT_JOY_BINDS)
	var code := String(p_joy.get(suffix, ""))
	if code.is_empty():
		return false
	if event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed:
		return code == ("btn:%d" % (event as InputEventJoypadButton).button_index)
	if event is InputEventJoypadMotion:
		var jm := event as InputEventJoypadMotion
		if absf(jm.axis_value) >= 0.55:
			var s := "+" if jm.axis_value > 0.0 else "-"
			return code == ("axis:%d%s" % [jm.axis, s])
	return false


func set_joy_assignment(player_index: int, device_pref: int) -> void:
	joy_assignments[clampi(player_index - 1, 0, 1)] = device_pref
	_save_controls()
	controls_changed.emit()


func rebind_keyboard(player_index: int, suffix: StringName, keycode: int) -> void:
	if _dual_kb_active:
		var d_map: Dictionary = dual_kb_binds.get(player_index, (DEFAULT_KB_BINDS[1] as Dictionary).duplicate())
		for other_suf in d_map.keys():
			if other_suf != suffix and int(d_map[other_suf]) == keycode:
				d_map[other_suf] = int(d_map.get(suffix, 0))
		d_map[suffix] = keycode
		dual_kb_binds[player_index] = d_map
		if player_index == 1:
			_dual_kb_custom_p1 = true
		_sync_dual_kb_binds_to_bridge()
		_save_controls()
		controls_changed.emit()
		return
	var p_map: Dictionary = kb_binds.get(player_index, {})
	for other_suf in p_map.keys():
		if other_suf != suffix and int(p_map[other_suf]) == keycode:
			p_map[other_suf] = int(p_map.get(suffix, 0))
	p_map[suffix] = keycode
	kb_binds[player_index] = p_map
	if player_index == 1 and not _dual_kb_custom_p1:
		dual_kb_binds[1] = p_map.duplicate()
	_sync_keyboard_input_map()
	_save_controls()
	controls_changed.emit()


func rebind_joypad(player_index: int, suffix: StringName, code: String) -> void:
	var p_map: Dictionary = joy_binds.get(player_index, DEFAULT_JOY_BINDS.duplicate())
	for other_suf in p_map.keys():
		if other_suf != suffix and String(p_map[other_suf]) == code:
			p_map[other_suf] = String(p_map.get(suffix, ""))
	p_map[suffix] = code
	joy_binds[player_index] = p_map
	_save_controls()
	controls_changed.emit()


func reset_controls_to_defaults() -> void:
	joy_assignments = [-1, -1]
	_apply_default_keybinds()
	_save_controls()
	controls_changed.emit()


func get_action_key_label(player_index: int, suffix: StringName) -> String:
	var src: Dictionary = dual_kb_binds if _dual_kb_active else kb_binds
	var kc := int((src.get(player_index, {}) as Dictionary).get(suffix, 0))
	if kc <= 0:
		return "---"
	match kc:
		KEY_SEMICOLON: return ";"
		KEY_APOSTROPHE: return "'"
		KEY_BACKSLASH: return "\\"
		KEY_SLASH: return "/"
		KEY_ENTER, KEY_KP_ENTER: return "ENTER"
		KEY_SPACE: return "SPACE"
		KEY_LEFT: return "LEFT"
		KEY_RIGHT: return "RIGHT"
		KEY_UP: return "UP"
		KEY_DOWN: return "DOWN"
		_: return OS.get_keycode_string(kc).to_upper()


func get_action_joy_label(player_index: int, suffix: StringName) -> String:
	var code := String((joy_binds.get(player_index, {}) as Dictionary).get(suffix, ""))
	if code.is_empty():
		return "---"
	if code.begins_with("btn:"):
		var b := int(code.substr(4))
		match b:
			JOY_BUTTON_A: return "A / CROSS"
			JOY_BUTTON_B: return "B / CIRCLE"
			JOY_BUTTON_X: return "X / SQUARE"
			JOY_BUTTON_Y: return "Y / TRIANGLE"
			JOY_BUTTON_LEFT_SHOULDER: return "LB / L1"
			JOY_BUTTON_RIGHT_SHOULDER: return "RB / R1"
			JOY_BUTTON_DPAD_UP: return "D-UP"
			JOY_BUTTON_DPAD_DOWN: return "D-DOWN"
			JOY_BUTTON_DPAD_LEFT: return "D-LEFT"
			JOY_BUTTON_DPAD_RIGHT: return "D-RIGHT"
			JOY_BUTTON_BACK: return "SELECT"
			JOY_BUTTON_START: return "START"
			_: return "BTN %d" % b
	if code == "axis:4+": return "LT / L2"
	if code == "axis:5+": return "RT / R2"
	return code.to_upper()


func joy_assignment_label(player_index: int) -> String:
	var pref: int = joy_assignments[clampi(player_index - 1, 0, 1)]
	if pref == -2:
		return "KEYBOARD ONLY"
	var active := joy_device_for_player(player_index)
	if pref == -1:
		if active >= 0:
			var jn := Input.get_joy_name(active).strip_edges()
			return "AUTO (PAD %d: %s)" % [active + 1, jn.left(18)]
		return "AUTO (KEYBOARD)"
	if active >= 0:
		return "PAD %d (%s)" % [pref + 1, Input.get_joy_name(pref).left(18)]
	return "PAD %d (DISCONNECTED)" % (pref + 1)


func _load_controls() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CONTROLS_SAVE_PATH) != OK:
		return
	joy_assignments[0] = int(cfg.get_value("devices", "p1_joy", -1))
	joy_assignments[1] = int(cfg.get_value("devices", "p2_joy", -1))
	for p_idx in [1, 2]:
		var sec_kb := "p%d_kb" % p_idx
		var sec_dual := "p%d_dual_kb" % p_idx
		var sec_joy := "p%d_joy" % p_idx
		var has_dual_sec := cfg.has_section(sec_dual)
		if p_idx == 1 and has_dual_sec:
			_dual_kb_custom_p1 = true
		for suffix in CONTROL_ACTIONS:
			var sk := String(suffix)
			if cfg.has_section_key(sec_kb, sk):
				kb_binds[p_idx][suffix] = int(cfg.get_value(sec_kb, sk, 0))
			if cfg.has_section_key(sec_dual, sk):
				dual_kb_binds[p_idx][suffix] = int(cfg.get_value(sec_dual, sk, 0))
			if cfg.has_section_key(sec_joy, sk):
				joy_binds[p_idx][suffix] = String(cfg.get_value(sec_joy, sk, ""))
	if not _dual_kb_custom_p1:
		dual_kb_binds[1] = (kb_binds[1] as Dictionary).duplicate()
	_sync_keyboard_input_map()


func _save_controls() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("devices", "p1_joy", joy_assignments[0])
	cfg.set_value("devices", "p2_joy", joy_assignments[1])
	for p_idx in [1, 2]:
		var sec_kb := "p%d_kb" % p_idx
		var sec_dual := "p%d_dual_kb" % p_idx
		var sec_joy := "p%d_joy" % p_idx
		for suffix in CONTROL_ACTIONS:
			var sk := String(suffix)
			cfg.set_value(sec_kb, sk, int((kb_binds[p_idx] as Dictionary).get(suffix, 0)))
			cfg.set_value(sec_dual, sk, int((dual_kb_binds[p_idx] as Dictionary).get(suffix, 0)))
			cfg.set_value(sec_joy, sk, String((joy_binds[p_idx] as Dictionary).get(suffix, "")))
	cfg.save(CONTROLS_SAVE_PATH)


func is_warrior_unlocked(warrior: WarriorData) -> bool:
	if warrior == null:
		return false
	if is_tournament():
		return (not warrior.is_boss) and (not warrior.is_dev)
	if warrior.is_dev:
		return cheat_dev_active and dev_selectable()
	if not warrior.is_boss:
		return true
	if cheat_gods_active and gods_selectable():
		return true
	return unlocked_gods.has(warrior.id)


func gods_selectable() -> bool:
	if is_tournament():
		return false
	return (mode in GOD_SELECT_MODES) or cheat_gods_active


func dev_selectable() -> bool:
	if is_tournament():
		return false
	return true


## True when every picked warrior is allowed right now (used to stop a rematch with cheat-unlocked gods).
func picks_still_allowed() -> bool:
	var all_picks: Array = []
	all_picks.append_array(picks)
	for side in team_picks:
		all_picks.append_array(side as Array)
	for w in all_picks:
		if w != null and not is_warrior_unlocked(w as WarriorData):
			return false
	return true


func unlock_god(god_id: StringName) -> bool:
	var is_valid_god := false
	for b in bosses:
		if b.id == god_id:
			is_valid_god = true
			break
	if not is_valid_god:
		return false
	var newly_unlocked := not unlocked_gods.has(god_id)
	unlocked_gods[god_id] = true
	_save_progress()
	return newly_unlocked


func unlocked_god_count() -> int:
	return unlocked_gods.size()


func god_unlock_hint(god_id: StringName) -> String:
	match god_id:
		&"zeus":
			return "Defeat Zeus in Arcade\n(Match 8 Final Boss)"
		&"thor":
			return "Defeat Thor in Arcade\n(God Sub-Boss Gauntlet)"
		&"susanoo":
			return "Defeat Susanoo in Arcade\n(God Sub-Boss Gauntlet)"
		&"anubis":
			return "Defeat Anubis in Arcade\n(God Sub-Boss Gauntlet)"
		&"poseidon":
			return "Defeat Poseidon in Arcade\n(God Sub-Boss Gauntlet)"
		_:
			return "Defeat this God in Arcade"


func is_arcade() -> bool:
	return mode == ARCADE


func is_god_rush() -> bool:
	return mode == GOD_RUSH


func is_survival() -> bool:
	return mode == SURVIVAL


func is_training() -> bool:
	return mode == TRAINING


func is_tag_team() -> bool:
	return mode == TAG_TEAM


func is_tournament() -> bool:
	return mode == TOURNAMENT


func get_net() -> Node:
	if _net_instance != null and is_instance_valid(_net_instance):
		return _net_instance
	var existing: Node = get_node_or_null("/root/NetworkManager")
	if existing != null:
		_net_instance = existing
		return _net_instance
	var scr := load("res://scripts/autoload/network_manager.gd") as GDScript
	if scr != null:
		_net_instance = scr.new()
		_net_instance.name = "NetworkManager"
		add_child(_net_instance)
	return _net_instance


func is_online() -> bool:
	var n: Node = get_net()
	return online_mode and n != null and bool(n.get("online_active"))


func find_warrior_by_id(warrior_id: StringName) -> WarriorData:
	for w in roster:
		if w != null and w.id == warrior_id:
			return w
	for d in dev_roster:
		if d != null and d.id == warrior_id:
			return d
	return roster[0] if not roster.is_empty() else null


func is_single_pick_mode() -> bool:
	return mode == ARCADE or mode == GOD_RUSH or mode == SURVIVAL


func is_cpu_opponent() -> bool:
	return mode == ARCADE or mode == GOD_RUSH or mode == SURVIVAL


func is_versus_cpu() -> bool:
	return (mode == VERSUS or mode == TAG_TEAM) and not online_mode and versus_p2_cpu


func rounds_to_win_current() -> int:
	if mode == SURVIVAL:
		return 1
	if mode == TRAINING:
		return 999
	if mode == TOURNAMENT:
		return clampi(tournament_rounds_to_win, 2, 5)
	return Balance.ROUNDS_TO_WIN


# --- Scene flow -------------------------------------------------------------

func start_mode(new_mode: int) -> void:
	replay_playback = false
	online_mode = false
	tournament_swap_controls = false
	var n: Node = get_net()
	if n != null and bool(n.get("online_active")):
		n.call("disconnect_session", false)
	mode = new_mode
	open_character_select()


func start_online_lobby() -> void:
	replay_playback = false
	online_mode = true
	screen_requested.emit(&"online_lobby")


func start_online_character_select() -> void:
	replay_playback = false
	online_mode = true
	var n: Node = get_net()
	if n != null:
		mode = int(n.get("match_mode"))
		n.call("reset_rematch_flags")
	open_character_select()


func start_tournament_setup() -> void:
	replay_playback = false
	online_mode = false
	tournament_swap_controls = false
	var n: Node = get_net()
	if n != null and bool(n.get("online_active")):
		n.call("disconnect_session", false)
	mode = TOURNAMENT
	tournament_banned_ids.clear()
	tournament_last_scores = [0, 0]
	screen_requested.emit(&"tournament_setup")


func start_online_tournament_setup() -> void:
	replay_playback = false
	online_mode = true
	tournament_swap_controls = false
	var n: Node = get_net()
	if n != null:
		n.call("reset_rematch_flags")
	mode = TOURNAMENT
	tournament_banned_ids.clear()
	tournament_last_scores = [0, 0]
	screen_requested.emit(&"tournament_setup")


func start_tournament_draft(rounds_target: int, bans_per_player: int) -> void:
	replay_playback = false
	mode = TOURNAMENT
	tournament_rounds_to_win = clampi(rounds_target, 2, 5)
	tournament_bans_per_player = clampi(bans_per_player, 1, 4)
	tournament_banned_ids.clear()
	tournament_last_scores = [0, 0]
	open_character_select()


func launch_online_match(stage_id: StringName, p1_id: StringName, p2_id: StringName, t1_ids: Array = [], t2_ids: Array = []) -> void:
	replay_playback = false
	online_mode = true
	versus_stage = stage_id
	if mode == TAG_TEAM and t1_ids.size() >= 3 and t2_ids.size() >= 3:
		var t1: Array[WarriorData] = []
		var t2: Array[WarriorData] = []
		for id_s in t1_ids:
			t1.append(find_warrior_by_id(StringName(id_s)))
		for id_s in t2_ids:
			t2.append(find_warrior_by_id(StringName(id_s)))
		team_picks = [t1, t2]
		picks = [t1[0], t2[0]]
	else:
		picks = [find_warrior_by_id(p1_id), find_warrior_by_id(p2_id)]
	_load_match()


func open_character_select() -> void:
	cheat_gods_active = false
	cheat_dev_active = false
	picks = [null, null]
	team_picks = [[], []]
	screen_requested.emit(&"character_select")


func go_to_main_menu() -> void:
	replay_playback = false
	online_mode = false
	var n: Node = get_net()
	if n != null and bool(n.get("online_active")):
		n.call("disconnect_session", true)
	cheat_gods_active = false
	cheat_dev_active = false
	screen_requested.emit(&"main_menu")


func set_versus_stage(stage: StringName) -> void:
	versus_stage = stage


## Connected to CharacterSelect.warrior_selected.
func on_warrior_selected(player: int, warrior: WarriorData) -> void:
	picks[player - 1] = warrior
	if mode == ARCADE:
		_start_run(warrior)
	elif mode == GOD_RUSH:
		_start_god_rush(warrior)
	elif mode == SURVIVAL:
		_start_survival(warrior)
	elif picks[0] != null and picks[1] != null:
		_load_match()


func on_tag_teams_selected(team1: Array[WarriorData], team2: Array[WarriorData]) -> void:
	team_picks = [team1.duplicate(), team2.duplicate()]
	picks = [team1[0], team2[0]]
	_load_match()


func restart_match() -> void:
	if mode == SURVIVAL:
		if picks[0] != null:
			_start_survival(picks[0])
		else:
			open_character_select()
		return
	_load_match()


func _start_god_rush(warrior: WarriorData) -> void:
	ladder_opponents.clear()
	for gid: StringName in GOD_RUSH_ORDER:
		for b in bosses:
			if b.id == gid:
				ladder_opponents.append(b)
				break
	if cheat_dev_active and not dev_roster.is_empty():
		var dev_pool: Array[WarriorData] = []
		for d in dev_roster:
			if d != warrior:
				dev_pool.append(d)
		if not dev_pool.is_empty():
			var rng := RandomNumberGenerator.new()
			rng.randomize()
			for i in range(dev_pool.size() - 1, 0, -1):
				var j := rng.randi_range(0, i)
				var tmp: WarriorData = dev_pool[i]
				dev_pool[i] = dev_pool[j]
				dev_pool[j] = tmp
			# Insert 2 secret Admin challengers into the God Rush gauntlet!
			ladder_opponents.insert(mini(1, ladder_opponents.size()), dev_pool[0])
			if dev_pool.size() > 1:
				ladder_opponents.insert(mini(3, ladder_opponents.size()), dev_pool[1])
	ladder_step = 0
	continues = 2
	score = 0
	rounds_won_in_run = 0
	survival_carry_hp = -1.0
	_load_match()


func _start_survival(warrior: WarriorData) -> void:
	_survival_rng.randomize()
	ladder_opponents.clear()
	survival_streak = 0
	survival_carry_hp = -1.0
	ladder_step = 0
	continues = 0
	score = 0
	rounds_won_in_run = 0
	ladder_opponents.append(_pick_next_survival_opponent(warrior, 0))
	_load_match()


func _pick_next_survival_opponent(player_w: WarriorData, streak_idx: int) -> WarriorData:
	# Every 4th bout brings a Mythic God boss challenger!
	var pool: Array[WarriorData] = []
	if streak_idx > 0 and (streak_idx + 1) % 4 == 0:
		for b in bosses:
			pool.append(b)
	else:
		for m in mortal_roster:
			if m != player_w:
				pool.append(m)
	if cheat_dev_active:
		for d in dev_roster:
			if d != player_w:
				pool.append(d)
	if pool.is_empty():
		return roster[0]
	return pool[_survival_rng.randi_range(0, pool.size() - 1)]


func _start_run(warrior: WarriorData) -> void:
	# 5 RANDOM mortal champions -> 2 RANDOM God Sub-Bosses (weaker than Zeus) -> ZEUS (Final Big Boss)!
	ladder_opponents.clear()
	var rng := RandomNumberGenerator.new()
	rng.randomize()

	var mortals: Array[WarriorData] = []
	for w in roster:
		if not w.is_boss and w != warrior:
			mortals.append(w)
	if cheat_dev_active:
		for d in dev_roster:
			if d != warrior:
				mortals.append(d)
	# Fisher-Yates shuffle for true run-to-run variety
	for i in range(mortals.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: WarriorData = mortals[i]
		mortals[i] = mortals[j]
		mortals[j] = tmp
	var mortal_count := mini(5, mortals.size())
	for i in range(mortal_count):
		ladder_opponents.append(mortals[i])

	# 2 random God Sub-Bosses (from Thor, Susanoo, Anubis — excluding player if playing a God)
	var sub_gods: Array[WarriorData] = []
	for b in bosses:
		if b.id != &"zeus" and b != warrior:
			sub_gods.append(b)
	for i in range(sub_gods.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp_b: WarriorData = sub_gods[i]
		sub_gods[i] = sub_gods[j]
		sub_gods[j] = tmp_b
	var sub_count := mini(2, sub_gods.size())
	for i in range(sub_count):
		ladder_opponents.append(sub_gods[i])

	# Match 8: Zeus is ALWAYS the Final Big Boss!
	ladder_opponents.append(zeus)
	ladder_step = 0
	continues = Balance.ARCADE_CONTINUES
	score = 0
	rounds_won_in_run = 0
	_load_match()


func _load_match() -> void:
	screen_requested.emit(&"match")


func begin_active_match() -> void:
	match_started.emit(current_stage(), picks[0], current_opponent())


# --- Signal handlers (GDD Section 8.5) --------------------------------------

## Connected to RoundManager.round_ended.
func on_round_ended(winner: int, _reason: StringName) -> void:
	if (is_arcade() or is_god_rush() or is_survival()) and (winner == 1 or winner == 3):
		rounds_won_in_run += 1


## Connected to RoundManager.match_ended.
func on_match_ended(winner: int, perfect: bool, winner_health: int) -> void:
	if replay_playback:
		replay_playback = false
		screen_requested.emit(&"result")
		return
	total_matches += 1
	if winner == 1:
		total_wins += 1
	if is_online():
		var nm_end: Node = get_net()
		if nm_end != null:
			var local_p := int(nm_end.get("local_player_index"))
			if winner == local_p:
				online_elo = mini(2400, online_elo + 24)
			elif winner > 0:
				online_elo = maxi(600, online_elo - 18)
			nm_end.call("stop_match_rollback")
	_save_progress()
	# Keep cheat_gods_active / cheat_dev_active alive across Rematches!
	# They reset cleanly when returning to Character Select or Main Menu.
	last_result = {"winner": winner, "perfect": perfect, "outcome": &"", "gained": 0}
	if mode == ARCADE or mode == GOD_RUSH:
		if winner == 1:
			var gained := Balance.SCORE_MATCH_WIN + Balance.SCORE_PER_HEALTH * winner_health
			if perfect:
				gained += Balance.SCORE_PERFECT
			score += gained
			last_result["gained"] = gained
			last_result["outcome"] = &"win"
			var defeated_opp: WarriorData = current_opponent()
			if defeated_opp != null and defeated_opp.is_boss:
				var newly := unlock_god(defeated_opp.id)
				last_result["defeated_god"] = defeated_opp
				last_result["newly_unlocked_god"] = newly
			if ladder_step >= ladder_opponents.size() - 1:
				if mode == GOD_RUSH:
					god_rush_clears += 1
				elif mode == ARCADE:
					if score > arcade_high_score:
						arcade_high_score = score
					if picks[0] != null:
						arcade_cleared_champions[(picks[0] as WarriorData).id] = true
				_save_progress()
				run_completed.emit(score)
				return
			last_result["next"] = ladder_opponents[ladder_step + 1]
		else:
			last_result["outcome"] = &"lose"
	elif mode == SURVIVAL:
		if winner == 1:
			survival_streak += 1
			if survival_streak > survival_best_streak:
				survival_best_streak = survival_streak
				_save_progress()
			var p1_w: WarriorData = picks[0]
			var max_hp := float(p1_w.max_health) if p1_w != null else 220.0
			var heal_pct := 0.45 if perfect else 0.30
			survival_carry_hp = minf(max_hp, float(winner_health) + max_hp * heal_pct)
			var gained := 800 + winner_health * 10 + (400 if perfect else 0)
			score += gained
			var next_opp := _pick_next_survival_opponent(p1_w, survival_streak)
			ladder_opponents.append(next_opp)
			last_result["gained"] = gained
			last_result["outcome"] = &"win"
			last_result["next"] = next_opp
			last_result["streak"] = survival_streak
		else:
			if survival_streak > survival_best_streak:
				survival_best_streak = survival_streak
				_save_progress()
			last_result["outcome"] = &"lose"
			last_result["streak"] = survival_streak
	elif mode == TOURNAMENT:
		last_result["outcome"] = &"tournament" if winner > 0 else &"no_contest"
		last_result["scores"] = tournament_last_scores.duplicate()
		last_result["target_rounds"] = tournament_rounds_to_win
		last_result["banned_ids"] = tournament_banned_ids.duplicate()
	else:
		last_result["outcome"] = &"versus" if winner > 0 else &"no_contest"
	screen_requested.emit(&"result")


## Connected to ResultScreen.next_chosen.
func on_next_chosen() -> void:
	if mode == ARCADE or mode == GOD_RUSH or mode == SURVIVAL:
		ladder_step += 1
	elif picks[0] == null or picks[1] == null:
		open_character_select()
		return
	_load_match()


## Immediately restarts the current Arcade / God Rush / Survival run with the same champion (Game Over RETRY RUN).
func retry_run() -> void:
	var p1: WarriorData = picks[0]
	if p1 == null:
		open_character_select()
		return
	if mode == GOD_RUSH:
		_start_god_rush(p1)
	elif mode == SURVIVAL:
		_start_survival(p1)
	elif mode == ARCADE:
		_start_run(p1)
	else:
		restart_match()


## Connected to ResultScreen.retry_chosen.
func on_retry_chosen() -> void:
	if mode == SURVIVAL:
		_start_survival(picks[0])
		return
	if continues <= 0:
		game_over.emit()
		return
	continues -= 1
	_load_match()


## Connected to ResultScreen.quit_chosen.
func on_quit_chosen() -> void:
	open_character_select()


# --- Queries ----------------------------------------------------------------

func current_opponent() -> WarriorData:
	if replay_playback:
		return picks[1]
	if is_cpu_opponent():
		if ladder_opponents.is_empty():
			return picks[1] if picks[1] != null else (roster[0] if not roster.is_empty() else null)
		return ladder_opponents[clampi(ladder_step, 0, ladder_opponents.size() - 1)]
	return picks[1]


func current_cpu_tier() -> CpuTier:
	var vlist := _versus_tiers if not _versus_tiers.is_empty() else _tiers
	if mode == ARCADE:
		if ladder_cpu_tier >= 0:
			return vlist[clampi(ladder_cpu_tier, 0, vlist.size() - 1)]
		return _tiers[clampi(ladder_step, 0, _tiers.size() - 1)]
	if mode == GOD_RUSH:
		if ladder_cpu_tier >= 0:
			return vlist[clampi(ladder_cpu_tier, 0, vlist.size() - 1)]
		# Escalating God Rush tiers across all 5 Mythic Gods (Anubis -> Susanoo -> Poseidon -> Thor -> Zeus)!
		var gr_indices := [5, 5, 6, 6, 7]
		return _tiers[gr_indices[clampi(ladder_step, 0, gr_indices.size() - 1)]]
	if mode == SURVIVAL:
		if ladder_cpu_tier >= 0:
			return vlist[clampi(ladder_cpu_tier, 0, vlist.size() - 1)]
		var idx := clampi(mini(survival_streak / 2, 6), 0, _tiers.size() - 1)
		return _tiers[idx]
	if mode == TRAINING:
		return _tiers[2] # Medium reactive dummy when CPU FIGHT is enabled
	if is_versus_cpu():
		return vlist[clampi(versus_cpu_tier, 0, vlist.size() - 1)]
	return null


func current_stage() -> StringName:
	if replay_playback:
		return versus_stage
	if is_cpu_opponent():
		var opp := current_opponent()
		if opp != null and CHAMPION_HOME_STAGE.has(opp.id):
			return CHAMPION_HOME_STAGE[opp.id]
		return STAGE_ORDER[ladder_step % STAGE_ORDER.size()]
	return versus_stage


func stage_name(stage: StringName) -> String:
	return STAGES[stage]["name"]


func opponent_max_health() -> int:
	if mode == TAG_TEAM:
		return 155
	var tier := current_cpu_tier()
	if tier != null and mode != TRAINING and not is_versus_cpu():
		return tier.health
	return current_opponent().max_health


func match_label() -> String:
	var name_text := stage_name(current_stage()).to_upper()
	var net_prefix := ""
	if is_online():
		var n: Node = get_net()
		var tr_val := int(n.get("transport")) if n != null else 0
		net_prefix = "LAN " if tr_val == 1 else "ONLINE "
	match mode:
		ARCADE:
			return "ARCADE %d/%d   •   %s" % [ladder_step + 1, LADDER.size(), name_text]
		GOD_RUSH:
			return "GOD RUSH %d/%d   •   %s" % [ladder_step + 1, maxi(5, ladder_opponents.size()), name_text]
		SURVIVAL:
			return "SURVIVAL #%d (BEST %d)   •   %s" % [survival_streak + 1, survival_best_streak, name_text]
		TRAINING:
			return "TRAINING LAB   •   %s" % name_text
		TAG_TEAM:
			if is_versus_cpu():
				var t_lvl := "LV.10 PRO" if versus_cpu_tier >= 9 else ("LV.%d" % (versus_cpu_tier + 1))
				return "3V3 TAG VS CPU (%s)   •   %s" % [t_lvl, name_text]
			return "%s3V3 TAG BATTLE   •   %s" % [net_prefix, name_text]
		TOURNAMENT:
			return "%sTOURNAMENT (FIRST TO %d)   •   %s" % [net_prefix, tournament_rounds_to_win, name_text]
		_:
			if replay_playback:
				return "REPLAY   •   %s" % name_text
			if is_versus_cpu():
				var lvl_tag := "LV.10 PRO" if versus_cpu_tier >= 9 else ("LV.%d" % (versus_cpu_tier + 1))
				return "1P VS CPU (%s)   •   %s" % [lvl_tag, name_text]
			return "%sVERSUS   •   %s" % [net_prefix, name_text]
