extends Node
## Main scene (GDD Figure 5). Shows one screen at a time inside ScreenHolder,
## owns pausing (GDD Section 8.5), and drives clean diagonal slash transitions
## plus the editorial Tekken 8 / Victory-Screen style Pre-Battle VS Loading Screen.

signal pause_pressed

const SCREENS := {
	&"main_menu": preload("res://scenes/ui/main_menu/main_menu.tscn"),
	&"online_lobby": preload("res://scenes/ui/online_lobby/online_lobby.tscn"),
	&"tournament_setup": preload("res://scenes/ui/tournament_setup/tournament_setup.tscn"),
	&"character_select": preload("res://scenes/ui/character_select/character_select.tscn"),
	&"match": preload("res://scenes/match/match.tscn"),
	&"result": preload("res://scenes/ui/result_screen/result_screen.tscn"),
	&"ending": preload("res://scenes/ui/ending_screen/ending_screen.tscn"),
	&"game_over": preload("res://scenes/ui/game_over_screen/game_over_screen.tscn"),
}

const STAGE_BG_PATHS := {
	&"ancient_arena": "res://assets/sprites/stages/stage_1_ancient_arena.png",
	&"battlefield": "res://assets/sprites/stages/stage_2_battlefield.png",
	&"mythic_summit": "res://assets/sprites/stages/stage_3_mythic_summit.png",
	&"mactan_shore": "res://assets/sprites/stages/stage_mactan_shore.png",
	&"winter_forest": "res://assets/sprites/stages/stage_winter_forest.png",
	&"viking_fjord": "res://assets/sprites/stages/stage_viking_fjord.png",
	&"kyoto_shrine": "res://assets/sprites/stages/stage_kyoto_shrine.png",
	&"great_plains": "res://assets/sprites/stages/stage_great_plains.png",
	&"ayutthaya_ring": "res://assets/sprites/stages/stage_ayutthaya_ring.png",
	&"duat_temple": "res://assets/sprites/stages/stage_duat_temple.png",
	&"thermopylae_pass": "res://assets/sprites/stages/stage_thermopylae_pass.png",
	&"magellan_strait": "res://assets/sprites/stages/stage_magellan_strait.png",
	&"mongol_steppe": "res://assets/sprites/stages/stage_mongol_steppe.png",
	&"wu_pavilion": "res://assets/sprites/stages/stage_wu_pavilion.png",
	&"whitechapel_alley": "res://assets/sprites/stages/stage_whitechapel_alley.png",
	&"orleans_ramparts": "res://assets/sprites/stages/stage_orleans_ramparts.png",
	&"monte_cassino": "res://assets/sprites/stages/stage_monte_cassino.png",
	&"sunken_atlantis": "res://assets/sprites/stages/stage_sunken_atlantis.png",
	&"asgard_bifrost": "res://assets/sprites/stages/stage_asgard_bifrost.png",
	&"takamagahara_storm": "res://assets/sprites/stages/stage_takamagahara_storm.png",
}

var _current: Node
var _current_key: StringName = &""
var _target_screen: StringName = &""
var _transitioning := false
var _pending_screen: StringName = &""
var _transition_layer: TransitionOverlay
var _t_pause_req := [false, false]
var _t_resume_req := [false, false]
var _t_pause_timer := 0.0

@onready var screen_holder: Node = $ScreenHolder
@onready var pause_menu: PauseMenu = $PauseMenu


func _ready() -> void:
	GameState.screen_requested.connect(_on_screen_requested)
	GameState.run_completed.connect(_on_run_completed)
	GameState.game_over.connect(_on_game_over)
	GameState.get_net().connect(&"peer_disconnected_notice", _on_peer_disconnected_notice)
	GameState.get_net().connect(&"tournament_pause_event", _on_tournament_pause_event)
	pause_pressed.connect(pause_menu.open)
	pause_pressed.connect(_on_pause_pressed)
	pause_menu.resume_chosen.connect(_resume)
	pause_menu.resume_requested.connect(_on_tournament_resume_requested)
	pause_menu.restart_chosen.connect(_on_restart_chosen)
	pause_menu.menu_chosen.connect(_on_menu_chosen)

	_transition_layer = TransitionOverlay.new()
	add_child(_transition_layer)

	_swap_screen_immediate(&"main_menu")


func _process(delta: float) -> void:
	if _t_pause_timer > 0.0:
		_t_pause_timer -= delta
		if _t_pause_timer <= 0.0:
			_t_pause_req = [false, false]
			_notify_hud_pause_banner("")
	# Fail-safe watchdog: never allow a player to remain stuck on any online gameplay screen after peer disconnect!
	if not _transitioning and GameState.online_mode and _current_key in [&"tournament_setup", &"character_select", &"match", &"result"]:
		var nm: Node = GameState.get_net()
		if nm == null or not bool(nm.get("online_active")) or not bool(nm.get("peer_connected")):
			if nm != null and String(nm.get("last_disconnect_reason")).is_empty():
				nm.set("last_disconnect_reason", "Opponent left the session.")
			if pause_menu != null and pause_menu.visible:
				_resume()
			GameState.start_online_lobby()


func _notify_hud_pause_banner(txt: String) -> void:
	var hud_node := get_tree().root.find_child("HUD", true, false)
	if hud_node != null and hud_node.has_method(&"show_pause_request"):
		hud_node.call(&"show_pause_request", txt)


func _input(event: InputEvent) -> void:
	if _transitioning:
		if event.is_pressed() and not event.is_echo() and not GameState.is_online():
			if event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"p1_light") or event.is_action_pressed(&"p2_light"):
				_transition_layer.request_skip()
		return
	if _current_key == &"match" and not pause_menu.visible and event.is_pressed() and not event.is_echo():
		if GameState.is_tournament():
			_handle_tournament_pause_input(event)
			return
		var is_pause := event.is_action_pressed(&"pause") \
			or (event is InputEventKey and (event as InputEventKey).keycode == KEY_ESCAPE) \
			or (event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index == JOY_BUTTON_START)
		if is_pause:
			get_viewport().set_input_as_handled()
			pause_pressed.emit()


func _handle_tournament_pause_input(event: InputEvent) -> void:
	var is_esc := event.is_action_pressed(&"pause") or (event is InputEventKey and (event as InputEventKey).keycode == KEY_ESCAPE)
	var is_p2_key := (event is InputEventKey and (event as InputEventKey).keycode in [KEY_BACKSPACE, KEY_BACKSLASH])
	var is_pad_start := (event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index == JOY_BUTTON_START)
	if not (is_esc or is_p2_key or is_pad_start):
		return

	if GameState.is_online():
		if not (is_esc or is_pad_start):
			return
		get_viewport().set_input_as_handled()
		var nm: Node = GameState.get_net()
		var my_slot := clampi(int(nm.get("local_player_index")) - 1, 0, 1)
		_t_pause_req[my_slot] = true
		_t_pause_timer = 6.0
		nm.call("send_tournament_pause", {"a": "req", "s": my_slot})
		if _t_pause_req[0] and _t_pause_req[1]:
			_t_pause_req = [false, false]
			_t_pause_timer = 0.0
			_notify_hud_pause_banner("")
			nm.call("send_tournament_pause", {"a": "open"})
			pause_pressed.emit()
		else:
			_notify_hud_pause_banner("PAUSE REQUESTED  •  WAITING FOR OPPONENT TO PRESS [ESC]")
	else:
		# Local Tournament: BOTH CTRL 1 (ESC / Pad 1 Start) AND CTRL 2 (BACKSPACE / \ / Pad 2 Start) must confirm!
		var ctrl_slot := -1
		if is_pad_start:
			var dev := (event as InputEventJoypadButton).device
			var p2_dev := GameState.joy_device_for_player(2)
			ctrl_slot = 1 if (p2_dev >= 0 and dev == p2_dev) else 0
		elif is_esc:
			ctrl_slot = 0
		elif is_p2_key:
			ctrl_slot = 1
		if ctrl_slot < 0:
			return
		var side := (1 - ctrl_slot) if GameState.tournament_swap_controls else ctrl_slot
		get_viewport().set_input_as_handled()
		_t_pause_req[side] = true
		_t_pause_timer = 6.0
		if _t_pause_req[0] and _t_pause_req[1]:
			_t_pause_req = [false, false]
			_t_pause_timer = 0.0
			_notify_hud_pause_banner("")
			pause_pressed.emit()
		else:
			var other_side := 1 - side
			var other_ctrl := (1 - other_side) if GameState.tournament_swap_controls else other_side
			var req_key := "[ESC / START]" if other_ctrl == 0 else "[BACKSPACE / START]"
			_notify_hud_pause_banner("P%d REQUESTED PAUSE  •  P%d PRESS %s TO PAUSE" % [side + 1, other_side + 1, req_key])


func _on_tournament_pause_event(evt: Dictionary) -> void:
	if _current_key != &"match" or not GameState.is_tournament():
		return
	var act := String(evt.get("a", ""))
	match act:
		"req":
			var s := clampi(int(evt.get("s", 1)), 0, 1)
			_t_pause_req[s] = true
			_t_pause_timer = 6.0
			if _t_pause_req[0] and _t_pause_req[1]:
				_t_pause_req = [false, false]
				_t_pause_timer = 0.0
				_notify_hud_pause_banner("")
				if not pause_menu.visible:
					pause_pressed.emit()
			else:
				var nm: Node = GameState.get_net()
				var who := String(nm.call("get_p1_username" if s == 0 else "get_p2_username")) if nm != null else ("P1" if s == 0 else "P2")
				_notify_hud_pause_banner("%s REQUESTED PAUSE  •  PRESS [ESC] TO PAUSE" % who)
		"open":
			_t_pause_req = [false, false]
			_t_resume_req = [false, false]
			_t_pause_timer = 0.0
			_notify_hud_pause_banner("")
			if not pause_menu.visible:
				pause_pressed.emit()
		"resume_req":
			var rs := clampi(int(evt.get("s", 1)), 0, 1)
			_t_resume_req[rs] = true
			if _t_resume_req[0] and _t_resume_req[1]:
				_close_tournament_pause()
			elif pause_menu.visible:
				var nm_r: Node = GameState.get_net()
				var who_r := String(nm_r.call("get_p1_username" if rs == 0 else "get_p2_username")) if nm_r != null else ("P1" if rs == 0 else "P2")
				pause_menu.set_tournament_resume_status("%s READY TO RESUME  •  PRESS [ESC] OR RESUME TO CONTINUE" % who_r)
		"resume_go":
			_close_tournament_pause()
		"close":
			# Ignore unilateral close in Tournament mode; both players must agree to resume!
			if not GameState.is_tournament():
				_close_tournament_pause()


func _on_screen_requested(screen: StringName) -> void:
	if screen != &"match":
		_t_pause_req = [false, false]
		_t_resume_req = [false, false]
		_t_pause_timer = 0.0
		if pause_menu != null and pause_menu.visible:
			pause_menu.close()
		get_tree().paused = false
		if GameState.is_online():
			var nm: Node = GameState.get_net()
			if nm != null:
				nm.set("tournament_paused", false)
	_transition_to_screen.call_deferred(screen)


func _on_run_completed(_score: int) -> void:
	_transition_to_screen.call_deferred(&"ending")


func _on_game_over() -> void:
	_transition_to_screen.call_deferred(&"game_over")


func _transition_to_screen(screen: StringName) -> void:
	if _transitioning:
		_pending_screen = screen
		return
	_transitioning = true
	_target_screen = screen
	_pending_screen = &""
	if screen == &"match":
		var stage_id: StringName = GameState.current_stage()
		var p1: WarriorData = GameState.picks[0]
		var opp: WarriorData = GameState.current_opponent()
		await _transition_layer.play_vs_loading_enter(stage_id, p1, opp, STAGE_BG_PATHS.get(stage_id, ""))
		if _online_session_aborted():
			await _transition_layer.abort_vs_loading()
			_transitioning = false
			_target_screen = &""
			_pending_screen = &""
			_transition_to_screen.call_deferred(&"online_lobby")
			return
		_swap_screen_immediate(&"match")
		get_viewport().gui_release_focus()
		await _transition_layer.play_vs_loading_hold_and_exit()
		if _online_session_aborted():
			_transitioning = false
			_target_screen = &""
			_pending_screen = &""
			_transition_to_screen.call_deferred(&"online_lobby")
			return
		_transitioning = false
		_target_screen = &""
		GameState.begin_active_match()
	else:
		await _transition_layer.play_slash_close()
		if screen in [&"tournament_setup", &"character_select", &"result"] and _online_session_aborted():
			_swap_screen_immediate(&"online_lobby")
			await _transition_layer.play_slash_open()
			_transitioning = false
			_target_screen = &""
			_pending_screen = &""
			return
		_swap_screen_immediate(screen)
		await _transition_layer.play_slash_open()
		_transitioning = false
		_target_screen = &""
	if _pending_screen != &"":
		var next_s := _pending_screen
		_pending_screen = &""
		_transition_to_screen.call_deferred(next_s)


func _online_session_aborted() -> bool:
	if not GameState.online_mode:
		return false
	if _pending_screen == &"online_lobby" or _pending_screen == &"main_menu":
		return true
	var nm: Node = GameState.get_net()
	return nm == null or not bool(nm.get("online_active")) or not bool(nm.get("peer_connected"))


func _swap_screen_immediate(screen: StringName) -> void:
	if _current != null:
		screen_holder.remove_child(_current)
		_current.queue_free()
	var packed: PackedScene = SCREENS[screen]
	_current = packed.instantiate()
	_current_key = screen
	screen_holder.add_child(_current)
	if screen != &"match":
		AudioManager.play_music(&"menu")


func _on_pause_pressed() -> void:
	_t_resume_req = [false, false]
	# Never freeze the SceneTree during an online rollback match — peer must stay synced!
	if GameState.is_online():
		if GameState.is_tournament():
			GameState.get_net().set("tournament_paused", true)
	else:
		get_tree().paused = true


func _on_tournament_resume_requested(side: int) -> void:
	if not GameState.is_tournament():
		_resume()
		return
	if GameState.is_online():
		var nm: Node = GameState.get_net()
		var my_slot := clampi(int(nm.get("local_player_index")) - 1, 0, 1)
		_t_resume_req[my_slot] = true
		nm.call("send_tournament_pause", {"a": "resume_req", "s": my_slot})
		if _t_resume_req[0] and _t_resume_req[1]:
			nm.call("send_tournament_pause", {"a": "resume_go"})
			_close_tournament_pause()
		else:
			var opp_name := String(nm.call("get_p2_username" if my_slot == 0 else "get_p1_username"))
			pause_menu.set_tournament_resume_status("YOU ARE READY TO RESUME  •  WAITING FOR %s..." % opp_name)
	else:
		var use_side := side
		if use_side < 0:
			use_side = 0 if not _t_resume_req[0] else 1
		_t_resume_req[use_side] = true
		if _t_resume_req[0] and _t_resume_req[1]:
			_close_tournament_pause()
		else:
			var other := 1 - use_side
			var other_ctrl := (1 - other) if GameState.tournament_swap_controls else other
			var req_key := "[ESC / START]" if other_ctrl == 0 else "[BACKSPACE / START]"
			pause_menu.set_tournament_resume_status("P%d READY TO RESUME  •  P%d PRESS %s TO CONTINUE" % [use_side + 1, other + 1, req_key])


func _close_tournament_pause() -> void:
	_t_pause_req = [false, false]
	_t_resume_req = [false, false]
	_t_pause_timer = 0.0
	_notify_hud_pause_banner("")
	if GameState.is_online():
		GameState.get_net().set("tournament_paused", false)
	if pause_menu.visible:
		pause_menu.close()
	get_tree().paused = false


func _resume() -> void:
	_close_tournament_pause()


func _on_restart_chosen() -> void:
	_resume()
	if GameState.is_online():
		GameState.get_net().call("disconnect_session", true)
		GameState.start_online_lobby()
	else:
		GameState.restart_match()


func _on_menu_chosen() -> void:
	_resume()
	GameState.go_to_main_menu()


func _on_peer_disconnected_notice(_reason: String) -> void:
	var active_online_screens := [&"tournament_setup", &"character_select", &"match", &"result"]
	if _current_key in active_online_screens or _target_screen in active_online_screens or _pending_screen in active_online_screens:
		if pause_menu.visible:
			_resume()
		GameState.start_online_lobby()


class TransitionOverlay extends CanvasLayer:
	var _root: Control
	var _shutter: SlashShutter
	var _vs_root: Control
	var _vs_bg: TextureRect
	var _vs_fx: VsBackdropFx
	var _p1_shadow: TextureRect
	var _p2_shadow: TextureRect
	var _p1_bust: TextureRect
	var _p2_bust: TextureRect
	var _vs_label: Label
	var _stage_banner: Label
	var _turf_banner: Label
	var _p1_name: Label
	var _p1_origin: Label
	var _p2_name: Label
	var _p2_origin: Label
	var _load_label: Label
	var _skip_requested := false
	var _vs_elapsed := 0.0
	var _vs_active := false

	func _init() -> void:
		layer = 50
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _ready() -> void:
		_root = Control.new()
		_root.set_anchors_preset(Control.PRESET_FULL_RECT)
		_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_root)

		_build_vs_loading_screen()

		_shutter = SlashShutter.new()
		_shutter.set_anchors_preset(Control.PRESET_FULL_RECT)
		_shutter.visible = false
		_root.add_child(_shutter)

	func _build_vs_loading_screen() -> void:
		_vs_root = Control.new()
		_vs_root.set_anchors_preset(Control.PRESET_FULL_RECT)
		_vs_root.visible = false
		_vs_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.add_child(_vs_root)

		_vs_bg = TextureRect.new()
		_vs_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		_vs_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_vs_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_vs_bg.pivot_offset = Vector2(640.0, 360.0)
		_vs_bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_vs_bg.modulate = Color(0.50, 0.50, 0.56, 1.0)
		_vs_root.add_child(_vs_bg)

		_vs_fx = VsBackdropFx.new()
		_vs_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
		_vs_root.add_child(_vs_fx)

		# Stark ink silhouettes behind both busts
		_p1_shadow = _make_bust_rect(false)
		_p1_shadow.modulate = Color(0.015, 0.015, 0.025, 0.76)
		_vs_root.add_child(_p1_shadow)

		_p2_shadow = _make_bust_rect(true)
		_p2_shadow.modulate = Color(0.015, 0.015, 0.025, 0.76)
		_vs_root.add_child(_p2_shadow)

		_p1_bust = _make_bust_rect(false)
		_vs_root.add_child(_p1_bust)

		_p2_bust = _make_bust_rect(true)
		_vs_root.add_child(_p2_bust)

		# Feather-soft cinema top & bottom vignettes (NEVER thick black slabs covering portraits!)
		var bars := VsCinemaBars.new()
		bars.set_anchors_preset(Control.PRESET_FULL_RECT)
		_vs_root.add_child(bars)

		# Towering forged chrome-to-gold VS (Barlow Condensed Black Italic + crisp metallic bevel!)
		_vs_label = Label.new()
		_vs_label.text = "VS"
		_vs_label.offset_left = 460.0; _vs_label.offset_right = 820.0
		_vs_label.offset_top = 228.0; _vs_label.offset_bottom = 418.0
		_vs_label.pivot_offset = Vector2(180.0, 95.0)
		_vs_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_vs_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		SfxtUi.style_label(_vs_label, SfxtUi.font_impact(), 152, SfxtUi.BONE, 10, Vector2i(6, 8))
		HudElements.apply_metallic_sheen(_vs_label, SfxtUi.CHROME_HI, SfxtUi.GOLD_HI, SfxtUi.GOLD_DEEP, 1.8, 0.68, 0.0, 144.0, 22.0)
		_vs_root.add_child(_vs_label)

		# Top battlefield & match banner
		_stage_banner = Label.new()
		_stage_banner.set_anchors_preset(Control.PRESET_TOP_WIDE)
		_stage_banner.offset_top = 20.0; _stage_banner.offset_bottom = 52.0
		_stage_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		SfxtUi.style_label(_stage_banner, SfxtUi.font_display(), 24, SfxtUi.BONE, 4, Vector2i(2, 2))
		_vs_root.add_child(_stage_banner)

		_turf_banner = Label.new()
		_turf_banner.set_anchors_preset(Control.PRESET_TOP_WIDE)
		_turf_banner.offset_top = 52.0; _turf_banner.offset_bottom = 76.0
		_turf_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		SfxtUi.style_label(_turf_banner, SfxtUi.font_header(), 14, SfxtUi.GOLD_HI, 3, Vector2i(1, 1))
		_vs_root.add_child(_turf_banner)

		# Clean open lower-left P1 identity
		_p1_name = Label.new()
		_p1_name.offset_left = 54.0; _p1_name.offset_right = 604.0
		_p1_name.offset_top = 564.0; _p1_name.offset_bottom = 630.0
		SfxtUi.style_label(_p1_name, SfxtUi.font_display(), 52, SfxtUi.BONE, 5, Vector2i(3, 4))
		_vs_root.add_child(_p1_name)

		_p1_origin = Label.new()
		_p1_origin.offset_left = 56.0; _p1_origin.offset_right = 604.0
		_p1_origin.offset_top = 632.0; _p1_origin.offset_bottom = 658.0
		SfxtUi.style_label(_p1_origin, SfxtUi.font_header(), 14, SfxtUi.GOLD_HI, 3, Vector2i(1, 1))
		_vs_root.add_child(_p1_origin)

		# Clean open lower-right Opponent identity
		_p2_name = Label.new()
		_p2_name.offset_left = 676.0; _p2_name.offset_right = 1226.0
		_p2_name.offset_top = 564.0; _p2_name.offset_bottom = 630.0
		_p2_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		SfxtUi.style_label(_p2_name, SfxtUi.font_display(), 52, SfxtUi.BONE, 5, Vector2i(3, 4))
		_vs_root.add_child(_p2_name)

		_p2_origin = Label.new()
		_p2_origin.offset_left = 676.0; _p2_origin.offset_right = 1224.0
		_p2_origin.offset_top = 632.0; _p2_origin.offset_bottom = 658.0
		_p2_origin.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		SfxtUi.style_label(_p2_origin, SfxtUi.font_header(), 14, SfxtUi.P2_RED_HI, 3, Vector2i(1, 1))
		_vs_root.add_child(_p2_origin)

		_load_label = Label.new()
		_load_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		_load_label.offset_top = -38.0; _load_label.offset_bottom = -14.0
		_load_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_load_label.text = "LOADING ARENA..."
		SfxtUi.style_label(_load_label, SfxtUi.font_header(), 13, Color(0.86, 0.84, 0.80), 3, Vector2i(1, 1))
		_vs_root.add_child(_load_label)

	func _make_bust_rect(flip_x: bool) -> TextureRect:
		var r := TextureRect.new()
		r.offset_top = 42.0
		r.offset_bottom = 664.0
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		r.flip_h = flip_x
		return r

	func request_skip() -> void:
		if _vs_active and _vs_elapsed >= 0.50:
			_skip_requested = true

	func _process(delta: float) -> void:
		if _vs_active:
			_vs_elapsed += delta
			var s := 1.04 + _vs_elapsed * 0.024
			_vs_bg.scale = Vector2(s, s)
			var hold_dur := 1.20 if GameState.is_online() else 1.45
			_vs_fx.load_progress = clampf(_vs_elapsed / hold_dur, 0.0, 1.0)
			if GameState.is_online():
				_load_label.text = "SYNCHRONIZING FIGHTERS..."
			elif _vs_elapsed >= 0.50:
				_load_label.text = "[ENTER / A]  SKIP"

	func play_slash_close() -> void:
		_shutter.visible = true
		_shutter.progress = 0.0
		_shutter.opening = false
		var tw := create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_method(func(v: float) -> void:
			_shutter.progress = v
			_shutter.queue_redraw()
		, 0.0, 1.0, 0.16).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		await tw.finished

	func play_slash_open() -> void:
		_shutter.visible = true
		_shutter.opening = true
		_shutter.progress = 0.0
		var tw := create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_method(func(v: float) -> void:
			_shutter.progress = v
			_shutter.queue_redraw()
		, 0.0, 1.0, 0.20).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		await tw.finished
		_shutter.visible = false

	func play_vs_loading_enter(stage_id: StringName, p1: WarriorData, opp: WarriorData, bg_path: String) -> void:
		await play_slash_close()
		_skip_requested = false
		_vs_elapsed = 0.0
		_vs_active = true
		_vs_root.visible = true
		_vs_root.modulate.a = 1.0
		_vs_bg.scale = Vector2(1.04, 1.04)
		_load_label.text = "PREPARING ARENA"
		if bg_path != "" and ResourceLoader.exists(bg_path):
			_vs_bg.texture = load(bg_path) as Texture2D

		if p1 != null:
			_p1_bust.texture = p1.cutin_texture
			_p1_shadow.texture = p1.cutin_texture
			SfxtUi.fit_text(_p1_name, p1.display_name.to_upper(), 510.0, 52, 24)
			_p1_origin.text = "%s   •   %s" % [p1.homeland.to_upper(), p1.special_name.to_upper()]
			_vs_fx.p1_color = SfxtUi.GOLD
		if opp != null:
			_p2_bust.texture = opp.cutin_texture
			_p2_shadow.texture = opp.cutin_texture
			SfxtUi.fit_text(_p2_name, opp.display_name.to_upper(), 510.0, 52, 24)
			_p2_origin.text = "%s   •   %s" % [opp.homeland.to_upper(), opp.special_name.to_upper()]
			_vs_fx.p2_color = SfxtUi.CRIMSON

		_stage_banner.text = "%s   •   %s" % [GameState.match_label(), GameState.stage_name(stage_id).to_upper()]
		var turf_notes: Array[String] = []
		if not GameState.is_tournament():
			if p1 != null:
				var t1 := Balance.home_turf_for(stage_id, p1.id)
				if not t1.is_empty():
					turf_notes.append("%s HOME TURF (%s)" % [p1.display_name.to_upper(), String(t1.get("desc", "")).to_upper()])
			if opp != null and not (GameState.is_arcade() and opp.is_boss):
				var t2 := Balance.home_turf_for(stage_id, opp.id)
				if not t2.is_empty():
					turf_notes.append("%s HOME TURF (%s)" % [opp.display_name.to_upper(), String(t2.get("desc", "")).to_upper()])
		_turf_banner.text = "   |   ".join(turf_notes)
		_turf_banner.visible = not turf_notes.is_empty()

		_p1_bust.offset_left = -280.0; _p1_bust.offset_right = 380.0
		_p1_shadow.offset_left = -298.0; _p1_shadow.offset_right = 362.0
		_p2_bust.offset_left = 900.0; _p2_bust.offset_right = 1560.0
		_p2_shadow.offset_left = 918.0; _p2_shadow.offset_right = 1578.0
		_vs_label.scale = Vector2(2.1, 2.1)
		_vs_label.modulate.a = 0.0
		_vs_fx.flash = 0.85
		AudioManager.play_sfx(&"intro", -2.0)

		var open_tw := create_tween()
		open_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		open_tw.tween_property(_p1_bust, "offset_left", -36.0, 0.26).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		open_tw.parallel().tween_property(_p1_bust, "offset_right", 624.0, 0.26).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		open_tw.parallel().tween_property(_p1_shadow, "offset_left", -52.0, 0.30).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		open_tw.parallel().tween_property(_p1_shadow, "offset_right", 608.0, 0.30).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		open_tw.parallel().tween_property(_p2_bust, "offset_left", 656.0, 0.26).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		open_tw.parallel().tween_property(_p2_bust, "offset_right", 1316.0, 0.26).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		open_tw.parallel().tween_property(_p2_shadow, "offset_left", 672.0, 0.30).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		open_tw.parallel().tween_property(_p2_shadow, "offset_right", 1332.0, 0.30).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		open_tw.parallel().tween_property(_vs_label, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		open_tw.parallel().tween_property(_vs_label, "modulate:a", 1.0, 0.14)

		await play_slash_open()

	func play_vs_loading_hold_and_exit() -> void:
		var hold_dur := 1.20 if GameState.is_online() else 1.55
		while _vs_elapsed < hold_dur and (GameState.is_online() or not _skip_requested):
			if GameState.online_mode:
				var nm: Node = GameState.get_net()
				if nm == null or not bool(nm.get("online_active")) or not bool(nm.get("peer_connected")):
					break
			await get_tree().process_frame
		await play_slash_close()
		_vs_active = false
		_vs_root.visible = false
		await play_slash_open()

	func abort_vs_loading() -> void:
		await play_slash_close()
		_vs_active = false
		_vs_root.visible = false
		await play_slash_open()


class SlashShutter extends Control:
	var progress := 0.0
	var opening := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var slant := 150.0
		var obsidian := SfxtUi.INK

		if not opening:
			var reach := (w * 0.5 + slant) * progress
			var lx_top := reach; var lx_bot := reach - slant
			draw_colored_polygon(PackedVector2Array([Vector2(-slant, 0.0), Vector2(lx_top, 0.0), Vector2(lx_bot, h), Vector2(-slant, h)]), obsidian)
			draw_line(Vector2(lx_top, 0.0), Vector2(lx_bot, h), SfxtUi.GOLD, 3.5, true)
			var rx_top := w - reach + slant; var rx_bot := w - reach
			draw_colored_polygon(PackedVector2Array([Vector2(rx_top, 0.0), Vector2(w + slant, 0.0), Vector2(w + slant, h), Vector2(rx_bot, h)]), obsidian)
			draw_line(Vector2(rx_top, 0.0), Vector2(rx_bot, h), SfxtUi.CRIMSON, 3.5, true)
		else:
			var gap := (w * 0.5 + slant) * progress
			var lx_top := w * 0.5 + slant * 0.5 - gap; var lx_bot := w * 0.5 - slant * 0.5 - gap
			if lx_top > -slant:
				draw_colored_polygon(PackedVector2Array([Vector2(-slant, 0.0), Vector2(lx_top, 0.0), Vector2(lx_bot, h), Vector2(-slant, h)]), obsidian)
				draw_line(Vector2(lx_top, 0.0), Vector2(lx_bot, h), SfxtUi.GOLD, 3.0, true)
			var rx_top := w * 0.5 + slant * 0.5 + gap; var rx_bot := w * 0.5 - slant * 0.5 + gap
			if rx_bot < w + slant:
				draw_colored_polygon(PackedVector2Array([Vector2(rx_top, 0.0), Vector2(w + slant, 0.0), Vector2(w + slant, h), Vector2(rx_bot, h)]), obsidian)
				draw_line(Vector2(rx_top, 0.0), Vector2(rx_bot, h), SfxtUi.CRIMSON, 3.0, true)


class VsBackdropFx extends Control:
	var p1_color := SfxtUi.GOLD
	var p2_color := SfxtUi.CRIMSON
	var load_progress := 0.0
	var flash := 0.0
	var _t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_t += delta
		flash = maxf(0.0, flash - delta * 3.8)
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var left_poly := PackedVector2Array([Vector2(0.0, 0.0), Vector2(w * 0.5 + 64.0, 0.0), Vector2(w * 0.5 - 64.0, h), Vector2(0.0, h)])
		var right_poly := PackedVector2Array([Vector2(w * 0.5 + 64.0, 0.0), Vector2(w, 0.0), Vector2(w, h), Vector2(w * 0.5 - 64.0, h)])
		draw_polygon(left_poly, PackedColorArray([
			Color(p1_color.r * 0.34, p1_color.g * 0.34, p1_color.b * 0.42, 0.62),
			Color(0.025, 0.025, 0.038, 0.42),
			Color(0.025, 0.025, 0.038, 0.58),
			Color(p1_color.r * 0.24, p1_color.g * 0.24, p1_color.b * 0.32, 0.72),
		]))
		draw_polygon(right_poly, PackedColorArray([
			Color(0.025, 0.025, 0.038, 0.42),
			Color(p2_color.r * 0.38, p2_color.g * 0.28, p2_color.b * 0.26, 0.62),
			Color(p2_color.r * 0.28, p2_color.g * 0.20, p2_color.b * 0.18, 0.72),
			Color(0.025, 0.025, 0.038, 0.58),
		]))

		# Single forged diagonal gold spine (matching Victory Screen!)
		var spine := PackedVector2Array([
			Vector2(w * 0.5 + 60.0, 0.0), Vector2(w * 0.5 + 68.0, 0.0),
			Vector2(w * 0.5 - 60.0, h), Vector2(w * 0.5 - 68.0, h),
		])
		draw_polygon(spine, PackedColorArray([SfxtUi.GOLD_HI, SfxtUi.GOLD, SfxtUi.GOLD_DEEP, SfxtUi.GOLD]))

		# Sleek 4px gold loading progress bar at bottom edge
		draw_rect(Rect2(0.0, h - 5.0, w, 5.0), Color(0.06, 0.06, 0.08, 0.96))
		draw_rect(Rect2(0.0, h - 5.0, w * load_progress, 5.0), SfxtUi.GOLD)
		draw_rect(Rect2(maxf(0.0, w * load_progress - 20.0), h - 5.0, 20.0, 5.0), SfxtUi.GOLD_HI)

		if flash > 0.0:
			draw_rect(Rect2(0.0, 0.0, w, h), Color(1.0, 0.96, 0.86, flash * 0.32))


class VsCinemaBars extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var h := size.y
		# Feather-soft top & bottom cinema vignettes so the full-bleed stage & portraits breathe!
		draw_polygon(
			PackedVector2Array([Vector2(0.0, 0.0), Vector2(w, 0.0), Vector2(w, 108.0), Vector2(0.0, 108.0)]),
			PackedColorArray([
				Color(0.015, 0.016, 0.024, 0.86), Color(0.015, 0.016, 0.024, 0.86),
				Color(0.015, 0.016, 0.024, 0.0), Color(0.015, 0.016, 0.024, 0.0),
			])
		)
		draw_polygon(
			PackedVector2Array([Vector2(0.0, h - 220.0), Vector2(w, h - 220.0), Vector2(w, h), Vector2(0.0, h)]),
			PackedColorArray([
				Color(0.015, 0.016, 0.024, 0.0), Color(0.015, 0.016, 0.024, 0.0),
				Color(0.015, 0.016, 0.024, 0.92), Color(0.015, 0.016, 0.024, 0.92),
			])
		)
		# Chiseled angled forged P1 Gold & P2 Crimson accent blades under fighter names
		var p1_bar := SfxtUi.skew_rect_left_flush(56.0, 626.0, 140.0, 5.0, 6.0)
		SfxtUi.draw_poly_grad_v(self, p1_bar, SfxtUi.GOLD_HI, SfxtUi.GOLD)
		var p2_bar := SfxtUi.skew_rect_right_flush(w - 196.0, 626.0, 140.0, 5.0, 6.0)
		SfxtUi.draw_poly_grad_v(self, p2_bar, SfxtUi.CRIMSON_HI, SfxtUi.CRIMSON)
