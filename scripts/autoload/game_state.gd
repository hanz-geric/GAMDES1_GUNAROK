extends Node
## Autoload (GDD Figure 5): game mode, warrior picks, Arcade ladder step,
## continues and score. It decides which screen Main shows next and starts
## each match (GDD Section 8.5).

signal screen_requested(screen: StringName)
signal match_started(stage: StringName, p1: WarriorData, opponent: WarriorData)
signal run_completed(score: int)
signal game_over
signal dual_keyboard_changed(active: bool)

const DUAL_KB_PORT := 47291
const DUAL_KB_TIMEOUT := 1.5
const DUAL_KB_BITS := [
	&"left", &"right", &"jump", &"crouch",
	&"light", &"heavy", &"seize", &"block", &"ultimate", &"tag",
]

const ARCADE := 0
const VERSUS := 1
const GOD_RUSH := 2
const SURVIVAL := 3
const TRAINING := 4
const TAG_TEAM := 5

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
]
const CHAMPION_HOME_STAGE := {
	&"leonidas": &"ancient_arena",
	&"julius_caesar": &"ancient_arena",
	&"ragnar": &"viking_fjord",
	&"musashi": &"kyoto_shrine",
	&"lapu_lapu": &"mactan_shore",
	&"crazy_horse": &"great_plains",
	&"simo_hayha": &"winter_forest",
	&"nai_khanom_tom": &"ayutthaya_ring",
	&"zeus": &"mythic_summit",
	&"thor": &"viking_fjord",
	&"susanoo": &"kyoto_shrine",
	&"anubis": &"duat_temple",
}
const PROGRESS_SAVE_PATH := "user://gunarok_progress.cfg"

var mode := ARCADE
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
var training_dummy_mode := 0 # 0=STAND, 1=BLOCK, 2=JUMP, 3=CPU FIGHT
var last_result: Dictionary = {}
var _tiers: Array[CpuTier] = []
var _survival_rng := RandomNumberGenerator.new()
var _dual_kb_udp: PacketPeerUDP
var _dual_kb_active := false
var _dual_kb_last_seen := -10.0
var _dual_kb_masks: Array[int] = [0, 0]
var _dual_kb_saved_keys: Dictionary = {} # StringName -> Array[InputEvent]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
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
		_tiers.append(load(step["tier"]) as CpuTier)
	_load_progress()
	_init_dual_keyboard_bridge()


func _exit_tree() -> void:
	if _dual_kb_active:
		_set_dual_kb_active(false)
	if _dual_kb_udp != null:
		_dual_kb_udp.close()
		_dual_kb_udp = null


func _process(_delta: float) -> void:
	if _dual_kb_udp == null:
		return
	var now := Time.get_ticks_msec() * 0.001
	while _dual_kb_udp.get_available_packet_count() > 0:
		var pkt: PackedByteArray = _dual_kb_udp.get_packet()
		if pkt.size() < 10:
			continue
		# Magic header "GK2K"
		if pkt[0] != 71 or pkt[1] != 75 or pkt[2] != 50 or pkt[3] != 75:
			continue
		var p1_m := int(pkt[4]) | (int(pkt[5]) << 8)
		var p2_m := int(pkt[6]) | (int(pkt[7]) << 8)
		var flags := int(pkt[8]) | (int(pkt[9]) << 8)
		if (flags & 1) != 0:
			_dual_kb_last_seen = now
			if not _dual_kb_active:
				_set_dual_kb_active(true)
			_apply_dual_kb_mask(0, p1_m)
			_apply_dual_kb_mask(1, p2_m)
		else:
			if _dual_kb_active:
				_set_dual_kb_active(false)
	if _dual_kb_active and (now - _dual_kb_last_seen) > DUAL_KB_TIMEOUT:
		_set_dual_kb_active(false)


func _init_dual_keyboard_bridge() -> void:
	_dual_kb_udp = PacketPeerUDP.new()
	var err := _dual_kb_udp.bind(DUAL_KB_PORT, "127.0.0.1")
	if err != OK:
		_dual_kb_udp.close()
		_dual_kb_udp = null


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
		_dual_kb_active = true
		dual_keyboard_changed.emit(true)
	else:
		_apply_dual_kb_mask(0, 0)
		_apply_dual_kb_mask(1, 0)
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
		var pressed := (new_mask & bit) != 0
		var ev := InputEventAction.new()
		ev.action = StringName(prefix + String(DUAL_KB_BITS[bit_i]))
		ev.pressed = pressed
		ev.strength = 1.0 if pressed else 0.0
		Input.parse_input_event(ev)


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


func _save_progress() -> void:
	var cfg := ConfigFile.new()
	for b in bosses:
		cfg.set_value("unlocked_gods", String(b.id), unlocked_gods.has(b.id))
	cfg.set_value("records", "survival_best_streak", survival_best_streak)
	cfg.set_value("records", "god_rush_clears", god_rush_clears)
	cfg.save(PROGRESS_SAVE_PATH)


## Enforces WASD + U I O P + 0 (Ultimate) for P1 keyboard controls at startup.
func _apply_default_keybinds() -> void:
	var p1_map := {
		&"p1_left": [KEY_A],
		&"p1_right": [KEY_D],
		&"p1_jump": [KEY_W],
		&"p1_crouch": [KEY_S],
		&"p1_light": [KEY_U],
		&"p1_heavy": [KEY_I],
		&"p1_seize": [KEY_O],
		&"p1_block": [KEY_P],
		&"p1_ultimate": [KEY_0, KEY_KP_0],
	}
	for action: StringName in p1_map:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		# Keep joypad events, replace keyboard events with WASD + UIOP + 0
		var to_remove: Array[InputEvent] = []
		for ev in InputMap.action_get_events(action):
			if ev is InputEventKey:
				to_remove.append(ev)
		for ev in to_remove:
			InputMap.action_erase_event(action, ev)
		for kc in (p1_map[action] as Array):
			var kev := InputEventKey.new()
			kev.physical_keycode = kc
			kev.keycode = kc
			InputMap.action_add_event(action, kev)


func is_warrior_unlocked(warrior: WarriorData) -> bool:
	if warrior == null:
		return false
	if warrior.is_dev:
		return cheat_dev_active and dev_selectable()
	if not warrior.is_boss:
		return true
	if cheat_gods_active and gods_selectable():
		return true
	return unlocked_gods.has(warrior.id)


func gods_selectable() -> bool:
	return (mode in GOD_SELECT_MODES) or cheat_gods_active


func dev_selectable() -> bool:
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


func is_single_pick_mode() -> bool:
	return mode == ARCADE or mode == GOD_RUSH or mode == SURVIVAL


func is_cpu_opponent() -> bool:
	return mode == ARCADE or mode == GOD_RUSH or mode == SURVIVAL


func rounds_to_win_current() -> int:
	if mode == SURVIVAL:
		return 1
	if mode == TRAINING:
		return 999
	return Balance.ROUNDS_TO_WIN


# --- Scene flow -------------------------------------------------------------

func start_mode(new_mode: int) -> void:
	mode = new_mode
	open_character_select()


func open_character_select() -> void:
	cheat_gods_active = false
	cheat_dev_active = false
	picks = [null, null]
	team_picks = [[], []]
	screen_requested.emit(&"character_select")


func go_to_main_menu() -> void:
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
		survival_carry_hp = -1.0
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
	if is_arcade() and (winner == 1 or winner == 3):
		rounds_won_in_run += 1


## Connected to RoundManager.match_ended.
func on_match_ended(winner: int, perfect: bool, winner_health: int) -> void:
	if not (mode in [ARCADE, GOD_RUSH, SURVIVAL]):
		cheat_gods_active = false  # the secret god unlock only lasts for the one match
		cheat_dev_active = false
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
	else:
		last_result["outcome"] = &"versus" if winner > 0 else &"no_contest"
	screen_requested.emit(&"result")


## Connected to ResultScreen.next_chosen.
func on_next_chosen() -> void:
	if mode == ARCADE or mode == GOD_RUSH or mode == SURVIVAL:
		ladder_step += 1
	elif not picks_still_allowed():
		open_character_select()  # rematch with a cheat-unlocked god: back to select, gods are locked again
		return
	_load_match()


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
	if is_cpu_opponent():
		return ladder_opponents[clampi(ladder_step, 0, ladder_opponents.size() - 1)]
	return picks[1]


func current_cpu_tier() -> CpuTier:
	if mode == ARCADE:
		return _tiers[clampi(ladder_step, 0, _tiers.size() - 1)]
	if mode == GOD_RUSH:
		# Escalating God Rush tiers: Sub-Boss -> Sub-Boss+ -> Boss Zeus!
		var gr_indices := [5, 6, 6, 7]
		return _tiers[gr_indices[clampi(ladder_step, 0, gr_indices.size() - 1)]]
	if mode == SURVIVAL:
		var idx := clampi(mini(survival_streak / 2, 6), 0, _tiers.size() - 1)
		return _tiers[idx]
	if mode == TRAINING:
		return _tiers[2] # Medium reactive dummy when CPU FIGHT is enabled
	return null


func current_stage() -> StringName:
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
	if tier != null and mode != TRAINING:
		return tier.health
	return current_opponent().max_health


func match_label() -> String:
	var name_text := stage_name(current_stage()).to_upper()
	match mode:
		ARCADE:
			return "ARCADE %d/%d   •   %s" % [ladder_step + 1, LADDER.size(), name_text]
		GOD_RUSH:
			return "GOD RUSH %d/%d   •   %s" % [ladder_step + 1, maxi(4, ladder_opponents.size()), name_text]
		SURVIVAL:
			return "SURVIVAL #%d (BEST %d)   •   %s" % [survival_streak + 1, survival_best_streak, name_text]
		TRAINING:
			return "TRAINING LAB   •   %s" % name_text
		TAG_TEAM:
			return "3V3 TAG BATTLE   •   %s" % name_text
		_:
			return "VERSUS   •   %s" % name_text
