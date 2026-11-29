extends Node
## Autoload (GDD Figure 5): game mode, warrior picks, Arcade ladder step,
## continues and score. It decides which screen Main shows next and starts
## each match (GDD Section 8.5).

signal screen_requested(screen: StringName)
signal match_started(stage: StringName, p1: WarriorData, opponent: WarriorData)
signal run_completed(score: int)
signal game_over

const ARCADE := 0
const VERSUS := 1
const GOD_RUSH := 2
const SURVIVAL := 3
const TRAINING := 4
const TAG_TEAM := 5

const GOD_RUSH_ORDER := [&"anubis", &"susanoo", &"thor", &"zeus"]

const ROSTER_PATHS := [
	"res://data/warriors/leonidas.tres",
	"res://data/warriors/julius_caesar.tres",
	"res://data/warriors/ragnar.tres",
	"res://data/warriors/musashi.tres",
	"res://data/warriors/lapu_lapu.tres",
	"res://data/warriors/crazy_horse.tres",
	"res://data/warriors/simo_hayha.tres",
	"res://data/warriors/nai_khanom_tom.tres",
	"res://data/warriors/zeus.tres",
	"res://data/warriors/thor.tres",
	"res://data/warriors/susanoo.tres",
	"res://data/warriors/anubis.tres",
]
const BOSS_PATHS := [
	"res://data/warriors/zeus.tres",
	"res://data/warriors/thor.tres",
	"res://data/warriors/susanoo.tres",
	"res://data/warriors/anubis.tres",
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


func _ready() -> void:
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


func is_warrior_unlocked(warrior: WarriorData) -> bool:
	if warrior == null:
		return false
	if not warrior.is_boss:
		return true
	return unlocked_gods.has(warrior.id)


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
	picks = [null, null]
	team_picks = [[], []]
	screen_requested.emit(&"character_select")


func go_to_main_menu() -> void:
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
			return "GOD RUSH %d/4   •   %s" % [ladder_step + 1, name_text]
		SURVIVAL:
			return "SURVIVAL #%d (BEST %d)   •   %s" % [survival_streak + 1, survival_best_streak, name_text]
		TRAINING:
			return "TRAINING LAB   •   %s" % name_text
		TAG_TEAM:
			return "3V3 TAG BATTLE   •   %s" % name_text
		_:
			return "VERSUS   •   %s" % name_text
