extends Control
## AAA Living Character Select Showcase (SF6 / Guilty Gear / KOF XV layout):
## - Huge live P1 vs P2 cut-in busts + animated 2.65x fighting sprites on glowing bronze pedestals
## - Clean minimal nameplates + smoothly tweening metallic stat bars (zero clutter!)
## - Compact bottom-center chamfered portrait dock (8 Mortals + 4 Mythic Gods with lock_crest_pixel.png)
## - Live Stage Preview selector with Home-Turf badge detection in Versus Mode
## - Continuous living studio motion (spotlight beams, rotating astrolabe, rising forged embers)

signal warrior_selected(player: int, warrior: WarriorData)

const CARD_SCENE := preload("res://scenes/ui/character_select/warrior_card.tscn")
const LOCK_CREST_TEX := preload("res://assets/sprites/ui/lock_crest_pixel.png")
const HOME_TURF_TEX := preload("res://assets/sprites/ui/home_turf_badge.png")
const COLUMNS := 7
const P1_COLOR := Color(0.32, 0.86, 1.0)
const P2_COLOR := Color(1.0, 0.42, 0.22)

const STAGE_PREVIEW_PATHS := {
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
}

const STAGE_META := {
	&"ancient_arena": "MEDITERRANEAN COLOSSEUM  •  SUNLIT MARBLE",
	&"battlefield": "SCORCHED FRONTIER  •  ASH & EMBER",
	&"mythic_summit": "PEAK OF OLYMPUS  •  DIVINE STORM",
	&"mactan_shore": "PHILIPPINE COASTLINE  •  TROPICAL DAWN",
	&"winter_forest": "KARELIAN TAIGA  •  ARCTIC SNOWFALL",
	&"viking_fjord": "NORSE FJORD  •  FROZEN SEA MIST",
	&"kyoto_shrine": "GANRYUJIMA SHRINE  •  CHERRY BLOSSOMS",
	&"great_plains": "BLACK HILLS  •  GOLDEN PRAIRIE WIND",
	&"ayutthaya_ring": "AYUTTHAYA TEMPLE  •  TORCHLIT RING",
	&"duat_temple": "HALLS OF DUAT  •  OBSIDIAN UNDERWORLD",
}

const STAGE_COLS := 5

var _cards: Array[WarriorCard] = []
var _cursor := [0, 3]
var _locked := [false, false]
var _tag_draft: Array = [[], []] # Array of WarriorData (up to 3 per side in TAG_TEAM)
var _tag_slot_thumbs: Array = [[], []]
var _tag_slot_labels: Array = [[], []]
var _picking_stage := false
var _skip_announcer := false
var _starting := false
var _mortal_count := 0
var _cheat_buffer := ""
const GOD_CODE := "0926"
const DEV_CODE := "husshusshuss"
var _dev_code_buffer := ""
var _dev_header: Label
var _dev_grid: GridContainer
var _stage_index := 0
var _time := 0.0
var _arcade_cycle_timer := 0.0
var _arcade_preview_idx := 0

var _backdrop: SelectBackdrop
var _title_label: Label
var _mode_label: Label
var _vs_label: Label
var _hint_label: Label
var _controls_btn: Button
var _controls_open := false
var _mortal_grid: GridContainer
var _gods_grid: GridContainer
var _gods_header: Label

# Hero showcase nodes [P1, P2]
var _hero_busts: Array[TextureRect] = []
var _hero_sprites: Array[AnimatedSprite2D] = []
var _hero_locks: Array[TextureRect] = []
var _hero_tags: Array[Label] = []
var _hero_names: Array[Label] = []
var _hero_subs: Array[Label] = []
var _hero_ready: Array[Label] = []
var _stat_fills: Array = [[], []] # 3 ColorRects per player
var _bust_tweens: Array = [null, null]

# Versus Full-Screen AAA Stage Showcase Carousel
var _stage_overlay: Control
var _stage_bg_cur: TextureRect
var _stage_bg_next: TextureRect
var _stage_bg_tween: Tween
var _stage_counter_lbl: Label
var _stage_name_lbl: Label
var _stage_meta_lbl: Label
var _stage_turf_lbl: Label
var _stage_turf_icon: TextureRect
var _stage_p1_thumb: TextureRect
var _stage_p2_thumb: TextureRect
var _stage_matchup_lbl: Label
var _carousel_cards: Array[Panel] = []
var _carousel_imgs: Array[TextureRect] = []
var _carousel_lbls: Array[Label] = []
var _carousel_turfs: Array[Label] = []
var _stage_textures: Dictionary = {}

@onready var background_tex: TextureRect = $Background


func _ready() -> void:
	warrior_selected.connect(GameState.on_warrior_selected)
	GameState.dual_keyboard_changed.connect(_on_dual_keyboard_changed)
	_stage_index = maxi(0, GameState.STAGE_ORDER.find(GameState.versus_stage))

	_backdrop = SelectBackdrop.new()
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_backdrop)

	_build_hero_showcases()
	_build_header_and_vs()
	_build_roster_dock()
	_build_stage_overlay()
	_build_footer()
	_refresh(true)


func _exit_tree() -> void:
	# however the screen is left (back to menu, scene change), no name call / select scream may keep playing
	AudioManager.stop_pick_voice()
	if GameState.dual_keyboard_changed.is_connected(_on_dual_keyboard_changed):
		GameState.dual_keyboard_changed.disconnect(_on_dual_keyboard_changed)


## Nameplate is 340 px wide (36 px font).  Long names ("MIYAMOTO MUSASHI") shrink to fit instead of spilling
## into the middle of the screen; short names always get the full 36 px back.
func _set_hero_name(i: int, text: String) -> void:
	HudElements.fit_label_text(_hero_names[i], text, 306.0, 34, 18)


func _on_dual_keyboard_changed(_active: bool) -> void:
	_refresh(false)


func _build_header_and_vs() -> void:
	var top_bar := Control.new()
	top_bar.offset_left = 0.0
	top_bar.offset_right = 1280.0
	top_bar.offset_top = 0.0
	top_bar.offset_bottom = 64.0
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.draw.connect(func():
		top_bar.draw_rect(Rect2(0.0, 0.0, 1280.0, 62.0), Color(0.025, 0.025, 0.035, 0.88))
		top_bar.draw_rect(Rect2(24.0, 14.0, 5.0, 34.0), Color(0.94, 0.76, 0.28, 1.0))
		top_bar.draw_line(Vector2(0.0, 62.0), Vector2(1280.0, 62.0), Color(1.0, 1.0, 1.0, 0.14), 1.2)
	)
	add_child(top_bar)

	_title_label = Label.new()
	_title_label.offset_left = 38.0
	_title_label.offset_right = 560.0
	_title_label.offset_top = 10.0
	_title_label.offset_bottom = 44.0
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_title_label.text = "CHARACTER SELECT"
	HudElements.apply_aaa_style(_title_label, HudElements.kinetic_display(), 26, 2, Vector2(2, 2))
	_title_label.add_theme_color_override("font_color", Color(0.98, 0.99, 1.0))
	add_child(_title_label)

	_mode_label = Label.new()
	_mode_label.offset_left = 40.0
	_mode_label.offset_right = 900.0
	_mode_label.offset_top = 40.0
	_mode_label.offset_bottom = 58.0
	_mode_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	match GameState.mode:
		GameState.ARCADE:
			_mode_label.text = "ARCADE GAUNTLET  •  FIRST TO 3 ROUNDS"
		GameState.GOD_RUSH:
			_mode_label.text = "GOD RUSH  •  4 MYTHIC GODS BACK-TO-BACK"
		GameState.SURVIVAL:
			_mode_label.text = "ENDLESS SURVIVAL  •  BEST STREAK: %d" % GameState.survival_best_streak
		GameState.TRAINING:
			_mode_label.text = "TRAINING LAB  •  PICK YOUR FIGHTER & DUMMY"
		GameState.TAG_TEAM:
			_mode_label.text = "3V3 TAG BATTLE  •  DRAFT 3 WARRIORS EACH  (SWITCH MID-MATCH WITH Q / \\)"
		_:
			_mode_label.text = "2-PLAYER VERSUS  •  FIRST TO 3 ROUNDS"
	HudElements.apply_aaa_style(_mode_label, HudElements.studio_caps(), 13, 4, Vector2(1, 2))
	_mode_label.add_theme_color_override("font_color", Color(0.88, 0.82, 0.68))
	add_child(_mode_label)

	_vs_label = Label.new()
	_vs_label.offset_left = 556.0
	_vs_label.offset_top = 174.0
	_vs_label.offset_right = 724.0
	_vs_label.offset_bottom = 266.0
	_vs_label.pivot_offset = Vector2(84.0, 46.0)
	_vs_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vs_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_vs_label.text = "VS"
	HudElements.apply_aaa_style(_vs_label, HudElements.kinetic_display(), 64, 3, Vector2(3, 4))
	_vs_label.add_theme_color_override("font_color", Color(0.96, 0.86, 0.56))
	add_child(_vs_label)


func _build_hero_showcases() -> void:
	for i in 2:
		var is_p2 := (i == 1)
		# 1. Giant atmospheric Cut-In Bust behind the live fighting sprite
		var bust := TextureRect.new()
		bust.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bust.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		bust.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		bust.flip_h = is_p2
		bust.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not is_p2:
			bust.offset_left = -36.0
			bust.offset_right = 524.0
		else:
			bust.offset_left = 756.0
			bust.offset_right = 1316.0
		bust.offset_top = 48.0
		bust.offset_bottom = 448.0
		bust.modulate = Color(1.0, 1.0, 1.0, 0.48)
		add_child(bust)
		_hero_busts.append(bust)

		# 2. Live animated 2.65x pixel-art fighter standing on glowing bronze pedestal (feet at y = 399!)
		var spr := AnimatedSprite2D.new()
		spr.position = Vector2(212.0 if not is_p2 else 1068.0, 240.0)
		spr.scale = Vector2(2.90, 2.90)
		spr.flip_h = is_p2
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(spr)
		_hero_sprites.append(spr)

		# 3. Forged padlock emblem shown over silhouette when hovering a locked God
		var lock_ic := TextureRect.new()
		lock_ic.texture = LOCK_CREST_TEX
		lock_ic.visible = false
		lock_ic.offset_left = (176.0 if not is_p2 else 1032.0)
		lock_ic.offset_right = lock_ic.offset_left + 72.0
		lock_ic.offset_top = 240.0
		lock_ic.offset_bottom = 312.0
		lock_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lock_ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		lock_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(lock_ic)
		_hero_locks.append(lock_ic)

		# 4. Crisp minimal AAA Nameplate (zero bulky side box!)
		var left_x := 22.0 if not is_p2 else 938.0
		var right_x := 342.0 if not is_p2 else 1258.0
		var align := HORIZONTAL_ALIGNMENT_RIGHT if is_p2 else HORIZONTAL_ALIGNMENT_LEFT

		var tag := Label.new()
		tag.offset_left = left_x
		tag.offset_right = right_x
		tag.offset_top = 426.0
		tag.offset_bottom = 448.0
		tag.horizontal_alignment = align
		HudElements.apply_aaa_style(tag, HudElements.studio_caps(), 13, 4, Vector2(1, 2))
		tag.add_theme_color_override("font_color", P2_COLOR if is_p2 else P1_COLOR)
		add_child(tag)
		_hero_tags.append(tag)

		var nm := Label.new()
		nm.offset_left = left_x
		nm.offset_right = right_x
		nm.offset_top = 444.0
		nm.offset_bottom = 496.0
		nm.horizontal_alignment = align
		HudElements.apply_aaa_style(nm, HudElements.kinetic_display(), 36, 9, Vector2(3, 4))
		HudElements.apply_metallic_sheen(nm, Color(1.0, 0.99, 0.92), Color(0.98, 0.84, 0.42), Color(0.76, 0.46, 0.14), 1.4, 0.50, 0.0, 44.0)
		add_child(nm)
		_hero_names.append(nm)

		var sub := Label.new()
		sub.offset_left = left_x
		sub.offset_right = right_x
		sub.offset_top = 494.0
		sub.offset_bottom = 532.0
		sub.horizontal_alignment = align
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		HudElements.apply_aaa_style(sub, HudElements.studio_caps(), 12, 4, Vector2(1, 2))
		sub.add_theme_color_override("font_color", Color(0.86, 0.84, 0.78))
		add_child(sub)
		_hero_subs.append(sub)

		# 5. Three ultra-sleek animated metallic stat bars (PWR / RCH / SPD)
		var stat_names := ["PWR", "RCH", "SPD"]
		var fills: Array[ColorRect] = []
		for s_idx in 3:
			var row_y := 544.0 + float(s_idx) * 24.0
			var slbl := Label.new()
			slbl.text = stat_names[s_idx]
			slbl.offset_top = row_y - 3.0
			slbl.offset_bottom = row_y + 15.0
			HudElements.apply_aaa_style(slbl, HudElements.studio_caps(), 11, 3, Vector2(1, 1))
			slbl.add_theme_color_override("font_color", Color(0.84, 0.78, 0.64))
			var track := ColorRect.new()
			track.color = Color(0.05, 0.055, 0.08, 0.88)
			track.offset_top = row_y + 1.0
			track.offset_bottom = row_y + 11.0
			var fill := ColorRect.new()
			fill.color = Color(1.0, 0.80, 0.26)
			fill.offset_top = row_y + 2.0
			fill.offset_bottom = row_y + 10.0
			if not is_p2:
				slbl.offset_left = left_x
				slbl.offset_right = left_x + 42.0
				track.offset_left = left_x + 48.0
				track.offset_right = left_x + 258.0
				fill.offset_left = left_x + 50.0
				fill.offset_right = left_x + 150.0
			else:
				slbl.offset_left = right_x - 42.0
				slbl.offset_right = right_x
				slbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				track.offset_left = right_x - 258.0
				track.offset_right = right_x - 48.0
				fill.offset_left = right_x - 150.0
				fill.offset_right = right_x - 50.0
			add_child(slbl)
			add_child(track)
			add_child(fill)
			fills.append(fill)
		_stat_fills[i] = fills

		# 3-Slot Squad Draft Tray (only shown in 3V3 TAG BATTLE!)
		if GameState.is_tag_team():
			var squad_row := HBoxContainer.new()
			squad_row.offset_left = left_x
			squad_row.offset_right = right_x
			squad_row.offset_top = 620.0
			squad_row.offset_bottom = 674.0
			squad_row.alignment = BoxContainer.ALIGNMENT_END if is_p2 else BoxContainer.ALIGNMENT_BEGIN
			squad_row.add_theme_constant_override("separation", 8)
			add_child(squad_row)
			var thumbs: Array = []
			var lbls: Array = []
			for s in 3:
				var slot_p := Panel.new()
				slot_p.custom_minimum_size = Vector2(96.0, 52.0)
				var ssb := StyleBoxFlat.new()
				ssb.bg_color = Color(0.04, 0.045, 0.07, 0.92)
				ssb.set_border_width_all(2)
				ssb.border_color = (P2_COLOR if is_p2 else P1_COLOR).darkened(0.35)
				slot_p.add_theme_stylebox_override("panel", ssb)
				var clip := Control.new()
				clip.set_anchors_preset(Control.PRESET_FULL_RECT)
				clip.offset_left = 2.0; clip.offset_top = 2.0; clip.offset_right = -2.0; clip.offset_bottom = -2.0
				clip.clip_contents = true
				slot_p.add_child(clip)
				var tr := TextureRect.new()
				tr.set_anchors_preset(Control.PRESET_FULL_RECT)
				tr.offset_bottom = 8.0
				tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
				tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				tr.flip_h = is_p2
				clip.add_child(tr)
				var sl := Label.new()
				sl.set_anchors_preset(Control.PRESET_FULL_RECT)
				sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				sl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				sl.text = "SLOT %d" % (s + 1)
				HudElements.apply_aaa_style(sl, HudElements.studio_caps(), 10, 3, Vector2(1, 1))
				sl.add_theme_color_override("font_color", Color(0.68, 0.66, 0.62))
				slot_p.add_child(sl)
				squad_row.add_child(slot_p)
				thumbs.append(tr)
				lbls.append(sl)
			_tag_slot_thumbs[i] = thumbs
			_tag_slot_labels[i] = lbls

		# 6. Animated READY stamp on lock-in
		var rdy := Label.new()
		rdy.visible = false
		rdy.text = "READY"
		rdy.offset_left = left_x
		rdy.offset_right = right_x
		rdy.offset_top = 622.0
		rdy.offset_bottom = 664.0
		rdy.pivot_offset = Vector2(170.0, 21.0)
		rdy.horizontal_alignment = align
		HudElements.apply_aaa_style(rdy, HudElements.kinetic_display(), 32, 8, Vector2(3, 3))
		HudElements.apply_metallic_sheen(rdy, Color(1.0, 0.99, 0.86), Color(1.0, 0.82, 0.28), Color(0.84, 0.36, 0.08), 2.4, 0.72, 0.08, 36.0)
		add_child(rdy)
		_hero_ready.append(rdy)


func _build_roster_dock() -> void:
	# Clean compact bottom-center chamfered portrait dock (7-col Mortals + 5-col Gods + 5-col Devs)
	_mortal_grid = GridContainer.new()
	_mortal_grid.columns = COLUMNS
	_mortal_grid.offset_left = 355.0
	_mortal_grid.offset_right = 925.0
	_mortal_grid.add_theme_constant_override("h_separation", 4)
	_mortal_grid.add_theme_constant_override("v_separation", 4)
	add_child(_mortal_grid)
	for warrior in GameState.mortal_roster:
		var card := CARD_SCENE.instantiate() as WarriorCard
		_mortal_grid.add_child(card)
		card.setup(warrior, true)
		_cards.append(card)
	_mortal_count = _cards.size()

	_gods_header = Label.new()
	_gods_header.offset_left = 435.0
	_gods_header.offset_right = 845.0
	_gods_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gods_header.text = "MYTHIC GODS   %d / %d UNLOCKED" % [GameState.unlocked_god_count(), GameState.bosses.size()]
	HudElements.apply_aaa_style(_gods_header, HudElements.studio_caps(), 11, 4, Vector2(1, 1))
	_gods_header.add_theme_color_override("font_color", Color(1.0, 0.84, 0.32))
	add_child(_gods_header)

	_gods_grid = GridContainer.new()
	_gods_grid.columns = 5
	_gods_grid.offset_left = 435.0
	_gods_grid.offset_right = 845.0
	_gods_grid.add_theme_constant_override("h_separation", 5)
	_gods_grid.add_theme_constant_override("v_separation", 6)
	add_child(_gods_grid)
	for god in GameState.bosses:
		var card := CARD_SCENE.instantiate() as WarriorCard
		_gods_grid.add_child(card)
		card.setup(god, GameState.is_warrior_unlocked(god))
		_cards.append(card)

	_dev_header = Label.new()
	_dev_header.offset_left = 435.0
	_dev_header.offset_right = 845.0
	_dev_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dev_header.text = "SECRET DEV ROSTER   UNLOCKED"
	_dev_header.visible = false
	HudElements.apply_aaa_style(_dev_header, HudElements.studio_caps(), 11, 4, Vector2(1, 1))
	_dev_header.add_theme_color_override("font_color", Color(1.0, 0.42, 0.16))
	add_child(_dev_header)

	_dev_grid = GridContainer.new()
	_dev_grid.columns = 5
	_dev_grid.offset_left = 435.0
	_dev_grid.offset_right = 845.0
	_dev_grid.add_theme_constant_override("h_separation", 5)
	_dev_grid.add_theme_constant_override("v_separation", 6)
	_dev_grid.visible = false
	add_child(_dev_grid)
	# No gods row in Arcade / God Rush / Survival unless 0926 cheat is active.
	_gods_header.visible = GameState.gods_selectable()
	_gods_grid.visible = GameState.gods_selectable()
	_layout_roster_grids()


func _layout_roster_grids() -> void:
	var show_gods := _gods_grid != null and _gods_grid.visible
	var show_devs := _dev_grid != null and _dev_grid.visible
	if show_gods and show_devs:
		_mortal_grid.offset_top = 398.0
		_mortal_grid.offset_bottom = 504.0
		_gods_header.offset_top = 508.0
		_gods_header.offset_bottom = 524.0
		_gods_grid.offset_top = 526.0
		_gods_grid.offset_bottom = 578.0
		_dev_header.offset_top = 582.0
		_dev_header.offset_bottom = 598.0
		_dev_grid.offset_top = 600.0
		_dev_grid.offset_bottom = 652.0
	elif show_gods:
		_mortal_grid.offset_top = 454.0
		_mortal_grid.offset_bottom = 560.0
		_gods_header.offset_top = 566.0
		_gods_header.offset_bottom = 584.0
		_gods_grid.offset_top = 588.0
		_gods_grid.offset_bottom = 640.0
	elif show_devs:
		_mortal_grid.offset_top = 454.0
		_mortal_grid.offset_bottom = 560.0
		_dev_header.offset_top = 566.0
		_dev_header.offset_bottom = 584.0
		_dev_grid.offset_top = 588.0
		_dev_grid.offset_bottom = 640.0
	else:
		_mortal_grid.offset_top = 516.0
		_mortal_grid.offset_bottom = 622.0


func _build_stage_overlay() -> void:
	# S-Tier AAA Stage Showcase Carousel (open panoramic art + depth carousel + editorial plates!)
	for sid: StringName in GameState.STAGE_ORDER:
		var path: String = STAGE_PREVIEW_PATHS.get(sid, "")
		if path != "" and ResourceLoader.exists(path):
			_stage_textures[sid] = load(path) as Texture2D

	_stage_overlay = Control.new()
	_stage_overlay.visible = false
	_stage_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage_overlay.z_index = 10
	add_child(_stage_overlay)

	# Full-bleed live panoramic stage backdrop with smooth crossfade
	_stage_bg_cur = TextureRect.new()
	_stage_bg_cur.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage_bg_cur.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_stage_bg_cur.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_stage_bg_cur.pivot_offset = Vector2(640.0, 360.0)
	_stage_bg_cur.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_stage_overlay.add_child(_stage_bg_cur)

	_stage_bg_next = TextureRect.new()
	_stage_bg_next.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage_bg_next.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_stage_bg_next.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_stage_bg_next.pivot_offset = Vector2(640.0, 360.0)
	_stage_bg_next.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_stage_bg_next.modulate.a = 0.0
	_stage_overlay.add_child(_stage_bg_next)

	# Soft cinema gradient scrim (leaves upper-center stage art wide-open & crisp!)
	var scrim := StageCinemaScrim.new()
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage_overlay.add_child(scrim)

	# Floating Top-Left Kinetic Title
	var hdr := Label.new()
	hdr.offset_left = 44.0
	hdr.offset_right = 520.0
	hdr.offset_top = 24.0
	hdr.offset_bottom = 76.0
	hdr.text = "SELECT STAGE"
	HudElements.apply_aaa_style(hdr, HudElements.kinetic_display(), 38, 10, Vector2(3, 4))
	hdr.add_theme_color_override("font_color", Color(0.98, 0.99, 1.0))
	_stage_overlay.add_child(hdr)

	# Floating Top-Right Matchup Strip (compact, zero bulky bar!)
	var mu_row := HBoxContainer.new()
	mu_row.offset_left = 720.0
	mu_row.offset_right = 1236.0
	mu_row.offset_top = 22.0
	mu_row.offset_bottom = 76.0
	mu_row.alignment = BoxContainer.ALIGNMENT_END
	mu_row.add_theme_constant_override("separation", 10)
	_stage_overlay.add_child(mu_row)

	_stage_p1_thumb = _make_stage_fighter_thumb(false)
	_stage_matchup_lbl = Label.new()
	HudElements.apply_aaa_style(_stage_matchup_lbl, HudElements.kinetic_name(), 16, 6, Vector2(2, 2))
	_stage_matchup_lbl.add_theme_color_override("font_color", Color(0.98, 0.94, 0.84))
	_stage_p2_thumb = _make_stage_fighter_thumb(true)
	mu_row.add_child(_stage_p1_thumb.get_parent())
	mu_row.add_child(_stage_matchup_lbl)
	mu_row.add_child(_stage_p2_thumb.get_parent())

	# Heroic Editorial Left Stage Nameplate (floating cleanly above carousel!)
	_stage_counter_lbl = Label.new()
	_stage_counter_lbl.offset_left = 48.0
	_stage_counter_lbl.offset_right = 400.0
	_stage_counter_lbl.offset_top = 390.0
	_stage_counter_lbl.offset_bottom = 412.0
	HudElements.apply_aaa_style(_stage_counter_lbl, HudElements.studio_caps(), 12, 4, Vector2(1, 1))
	_stage_counter_lbl.add_theme_color_override("font_color", Color(0.94, 0.78, 0.34))
	_stage_overlay.add_child(_stage_counter_lbl)

	_stage_name_lbl = Label.new()
	_stage_name_lbl.offset_left = 44.0
	_stage_name_lbl.offset_right = 1220.0
	_stage_name_lbl.offset_top = 412.0
	_stage_name_lbl.offset_bottom = 478.0
	_stage_name_lbl.clip_text = true
	HudElements.apply_aaa_style(_stage_name_lbl, HudElements.kinetic_display(), 62, 13, Vector2(4, 5))
	_stage_name_lbl.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	_stage_overlay.add_child(_stage_name_lbl)

	_stage_meta_lbl = Label.new()
	_stage_meta_lbl.offset_left = 48.0
	_stage_meta_lbl.offset_right = 960.0
	_stage_meta_lbl.offset_top = 478.0
	_stage_meta_lbl.offset_bottom = 502.0
	HudElements.apply_aaa_style(_stage_meta_lbl, HudElements.studio_caps(), 13, 5, Vector2(2, 2))
	_stage_meta_lbl.add_theme_color_override("font_color", Color(0.90, 0.88, 0.82))
	_stage_overlay.add_child(_stage_meta_lbl)

	var turf_row := HBoxContainer.new()
	turf_row.offset_left = 48.0
	turf_row.offset_right = 1040.0
	turf_row.offset_top = 504.0
	turf_row.offset_bottom = 532.0
	turf_row.add_theme_constant_override("separation", 8)
	_stage_overlay.add_child(turf_row)

	_stage_turf_icon = TextureRect.new()
	_stage_turf_icon.texture = HOME_TURF_TEX
	_stage_turf_icon.custom_minimum_size = Vector2(24.0, 24.0)
	_stage_turf_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_stage_turf_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_stage_turf_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	turf_row.add_child(_stage_turf_icon)

	_stage_turf_lbl = Label.new()
	HudElements.apply_aaa_style(_stage_turf_lbl, HudElements.studio_caps(), 13, 5, Vector2(1, 2))
	_stage_turf_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	turf_row.add_child(_stage_turf_lbl)

	# 5-Slot Depth Perspective Stage Showcase Carousel along the bottom deck
	var slot_specs := [
		{"cx": 164.0, "cy": 616.0, "w": 196.0, "h": 92.0, "a": 0.52, "z": 1, "active": false},
		{"cx": 384.0, "cy": 616.0, "w": 212.0, "h": 98.0, "a": 0.80, "z": 2, "active": false},
		{"cx": 640.0, "cy": 608.0, "w": 268.0, "h": 116.0, "a": 1.00, "z": 5, "active": true},
		{"cx": 896.0, "cy": 616.0, "w": 212.0, "h": 98.0, "a": 0.80, "z": 2, "active": false},
		{"cx": 1116.0, "cy": 616.0, "w": 196.0, "h": 92.0, "a": 0.52, "z": 1, "active": false},
	]
	for s_idx in slot_specs.size():
		var sp: Dictionary = slot_specs[s_idx]
		var w_c: float = float(sp["w"])
		var h_c: float = float(sp["h"])
		var is_mid: bool = bool(sp["active"])
		var card := Panel.new()
		card.offset_left = float(sp["cx"]) - w_c * 0.5
		card.offset_right = float(sp["cx"]) + w_c * 0.5
		card.offset_top = float(sp["cy"]) - h_c * 0.5
		card.offset_bottom = float(sp["cy"]) + h_c * 0.5
		card.pivot_offset = Vector2(w_c * 0.5, h_c * 0.5)
		card.z_index = int(sp["z"])
		card.modulate.a = float(sp["a"])
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.025, 0.025, 0.04, 1.0)
		sb.set_border_width_all(3 if is_mid else 2)
		sb.border_color = Color(0.96, 0.78, 0.28, 1.0) if is_mid else Color(1.0, 1.0, 1.0, 0.24)
		if is_mid:
			sb.shadow_color = Color(0.0, 0.0, 0.0, 0.85)
			sb.shadow_size = 20
		card.add_theme_stylebox_override("panel", sb)
		_stage_overlay.add_child(card)
		_carousel_cards.append(card)

		var img := TextureRect.new()
		img.set_anchors_preset(Control.PRESET_FULL_RECT)
		var pad := 3.0 if is_mid else 2.0
		img.offset_left = pad
		img.offset_top = pad
		img.offset_right = -pad
		img.offset_bottom = -pad
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		img.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		card.add_child(img)
		_carousel_imgs.append(img)

		var strip := ColorRect.new()
		strip.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		strip.offset_left = pad
		strip.offset_right = -pad
		strip.offset_top = -26.0 if is_mid else -20.0
		strip.offset_bottom = -pad
		strip.color = Color(0.02, 0.02, 0.035, 0.84)
		card.add_child(strip)

		var lbl := Label.new()
		lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		lbl.offset_left = 8.0
		lbl.offset_right = -8.0
		lbl.offset_top = -25.0 if is_mid else -19.0
		lbl.offset_bottom = -2.0
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.clip_text = true
		lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		HudElements.apply_aaa_style(lbl, HudElements.kinetic_name() if is_mid else HudElements.studio_caps(), 13 if is_mid else 9, 4 if is_mid else 3, Vector2(1, 1))
		lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72) if is_mid else Color(0.88, 0.86, 0.82))
		card.add_child(lbl)
		_carousel_lbls.append(lbl)

		var turf_tag := Label.new()
		turf_tag.offset_left = 8.0
		turf_tag.offset_top = 6.0
		turf_tag.offset_right = 110.0
		turf_tag.offset_bottom = 22.0
		turf_tag.text = "HOME TURF"
		turf_tag.visible = false
		HudElements.apply_aaa_style(turf_tag, HudElements.studio_caps(), 9, 3, Vector2(1, 1))
		turf_tag.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34))
		card.add_child(turf_tag)
		_carousel_turfs.append(turf_tag)

	var shint := Label.new()
	shint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	shint.offset_top = -32.0
	shint.offset_bottom = -8.0
	shint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shint.text = "LEFT / RIGHT  BROWSE STAGES     •     U / I / ENTER  FIGHT     •     P / ' / BACKSPACE  BACK"
	HudElements.apply_aaa_style(shint, HudElements.studio_caps(), 11, 4, Vector2(1, 1))
	shint.add_theme_color_override("font_color", Color(0.84, 0.80, 0.72))
	_stage_overlay.add_child(shint)


func _make_stage_fighter_thumb(flip_x: bool) -> TextureRect:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(56.0, 56.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.09, 1.0)
	sb.set_border_width_all(2)
	sb.border_color = P2_COLOR if flip_x else P1_COLOR
	frame.add_theme_stylebox_override("panel", sb)

	var clip := Control.new()
	clip.clip_contents = true
	frame.add_child(clip)

	var tr := TextureRect.new()
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.offset_bottom = 10.0
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.flip_h = flip_x
	clip.add_child(tr)
	return tr


func _build_footer() -> void:
	_hint_label = Label.new()
	_hint_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_hint_label.offset_top = -30.0
	_hint_label.offset_bottom = -8.0
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	HudElements.apply_aaa_style(_hint_label, HudElements.studio_caps(), 12, 4, Vector2(1, 1))
	_hint_label.add_theme_color_override("font_color", Color(0.78, 0.75, 0.68))
	add_child(_hint_label)

	_controls_btn = Button.new()
	_controls_btn.text = ""
	_controls_btn.flat = true
	_controls_btn.offset_left = 1028.0
	_controls_btn.offset_right = 1254.0
	_controls_btn.offset_top = 16.0
	_controls_btn.offset_bottom = 48.0
	var c_empty := StyleBoxEmpty.new()
	_controls_btn.add_theme_stylebox_override("normal", c_empty)
	_controls_btn.add_theme_stylebox_override("hover", c_empty)
	_controls_btn.add_theme_stylebox_override("pressed", c_empty)
	_controls_btn.add_theme_stylebox_override("focus", c_empty)
	var c_bg := Control.new()
	c_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	c_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c_bg.draw.connect(func():
		var bw := c_bg.size.x
		var bh := c_bg.size.y
		var s := 0.0
		var poly := PackedVector2Array([Vector2(s, 0.0), Vector2(bw, 0.0), Vector2(bw - s, bh), Vector2(0.0, bh)])
		c_bg.draw_colored_polygon(poly, Color(0.05, 0.07, 0.12, 0.94))
		c_bg.draw_colored_polygon(PackedVector2Array([Vector2(s, 0.0), Vector2(s + 4.0, 0.0), Vector2(4.0, bh), Vector2(0.0, bh)]), Color(0.32, 0.84, 1.0, 0.95))
		c_bg.draw_line(Vector2(s, 1.0), Vector2(bw, 1.0), Color(0.32, 0.84, 1.0, 0.72), 1.4, true)
		c_bg.draw_line(Vector2(0.0, bh - 1.0), Vector2(bw - s, bh - 1.0), Color(0.32, 0.84, 1.0, 0.35), 1.2, true)
	)
	_controls_btn.add_child(c_bg)
	var c_lbl := Label.new()
	c_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	c_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	c_lbl.text = "CONTROLS & PADS [F1]"
	HudElements.apply_aaa_style(c_lbl, HudElements.studio_caps(), 11, 3, Vector2(1, 1))
	c_lbl.add_theme_color_override("font_color", Color(0.88, 0.96, 1.0))
	c_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_controls_btn.add_child(c_lbl)
	_controls_btn.pressed.connect(_open_controls_menu)
	add_child(_controls_btn)


func _open_controls_menu() -> void:
	if _controls_open or _starting:
		return
	_controls_open = true
	_controls_btn.disabled = true
	AudioManager.play_sfx(&"ui_confirm")
	var cm := ControlsMenu.new()
	add_child(cm)
	cm.closed.connect(func():
		_controls_open = false
		_controls_btn.disabled = false
	)


func _process(delta: float) -> void:
	_time += delta
	# Subtle continuous living motion on background, VS emblem, hero busts, and stage arrows!
	if background_tex != null:
		var bg_s := 1.03 + 0.018 * sin(_time * 0.45)
		background_tex.scale = Vector2(bg_s, bg_s)
	if _vs_label != null:
		var vs_s := 1.0 + 0.045 * sin(_time * 3.4)
		_vs_label.scale = Vector2(vs_s, vs_s)
	for i in 2:
		if i < _hero_busts.size():
			_hero_busts[i].offset_top = 48.0 + sin(_time * 1.9 + float(i) * 1.7) * 5.0
			_hero_busts[i].offset_bottom = 448.0 + sin(_time * 1.9 + float(i) * 1.7) * 5.0
	if _picking_stage:
		var s := 1.05 + 0.025 * sin(_time * 0.32)
		_stage_bg_cur.scale = Vector2(s, s)
		_stage_bg_cur.position = Vector2(sin(_time * 0.20) * 14.0, cos(_time * 0.16) * 5.0)
		if _stage_bg_next.modulate.a > 0.001:
			_stage_bg_next.scale = Vector2(s, s)
			_stage_bg_next.position = _stage_bg_cur.position
	elif GameState.is_single_pick_mode():
		# Smoothly cycle shadowy gauntlet rivals on the right side!
		_arcade_cycle_timer += delta
		if _arcade_cycle_timer >= 2.2:
			_arcade_cycle_timer = 0.0
			var pool := GameState.bosses if GameState.is_god_rush() else GameState.roster
			_arcade_preview_idx = (_arcade_preview_idx + 1) % maxi(pool.size(), 1)
			_update_arcade_preview()


func _unhandled_input(event: InputEvent) -> void:
	if _controls_open:
		return
	if not (event.is_pressed() and not event.is_echo()):
		return
	if event is InputEventKey and (event as InputEventKey).keycode == KEY_F1:
		_open_controls_menu()
		get_viewport().set_input_as_handled()
		return
	if _starting and not _picking_stage:
		if event is InputEventKey:
			var kc: int = event.keycode
			if not (kc in [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META, KEY_CAPSLOCK]):
				_skip_announcer = true
				AudioManager.stop_pick_voice()
				if not GameState.is_single_pick_mode():
					_starting = false
					_open_stage_select()
				get_viewport().set_input_as_handled()
		return
	if _starting:
		return
	_feed_god_code(event)
	if _feed_dev_code(event):
		get_viewport().set_input_as_handled()
		return
	var no_picks: bool = (not bool(_locked[0])) and (not bool(_locked[1])) and (_tag_draft[0] as Array).is_empty() and (_tag_draft[1] as Array).is_empty()
	if event.is_action_pressed(&"menu_back") and no_picks and not _picking_stage:
		get_viewport().set_input_as_handled()
		AudioManager.stop_pick_voice()
		AudioManager.play_sfx(&"ui_back")
		GameState.go_to_main_menu()
		return
	if _picking_stage:
		_handle_stage_input(event)
		return
	if GameState.is_training():
		# 1-Player Training convenience: P1 picks fighter 1, then immediately picks the Dummy!
		var active_slot := 1 if _locked[0] else 0
		_handle_player_input(active_slot, event, true)
		return
	_handle_player_input(0, event, GameState.is_single_pick_mode())
	if not GameState.is_single_pick_mode():
		_handle_player_input(1, event, false)


func _is_deselect_pressed(i: int, event: InputEvent, allow_ui_keys: bool) -> bool:
	var p_num := 1 if (GameState.is_training() and i == 1) else (i + 1)
	var prefix := "p%d_" % p_num
	if event.is_action_pressed(prefix + "block") or event.is_action_pressed(prefix + "seize") or event.is_action_pressed(prefix + "ultimate"):
		return true
	if GameState.joy_event_matches_action(p_num, event, &"seize"):
		return true
	if allow_ui_keys and event.is_action_pressed(&"menu_back"):
		return true
	return false


func _handle_player_input(i: int, event: InputEvent, allow_ui_keys: bool) -> void:
	var p_num := 1 if (GameState.is_training() and i == 1) else (i + 1)
	var prefix := "p%d_" % p_num
	if _locked[i]:
		if _is_deselect_pressed(i, event, allow_ui_keys):
			_locked[i] = false
			if GameState.is_tag_team() and not (_tag_draft[i] as Array).is_empty():
				(_tag_draft[i] as Array).pop_back()
			AudioManager.play_sfx(&"ui_back")
			_refresh(false)
		return
	if GameState.is_tag_team() and not (_tag_draft[i] as Array).is_empty():
		if _is_deselect_pressed(i, event, allow_ui_keys):
			(_tag_draft[i] as Array).pop_back()
			AudioManager.play_sfx(&"ui_back")
			_refresh(false)
			return
	if GameState.is_training() and i == 1 and _is_deselect_pressed(1, event, true):
		_locked[0] = false
		AudioManager.play_sfx(&"ui_back")
		_refresh(false)
		return
	if _pressed(event, prefix + "left", allow_ui_keys, &"ui_left") or GameState.joy_event_matches_action(p_num, event, &"left"):
		_move_step(i, -1)
	elif _pressed(event, prefix + "right", allow_ui_keys, &"ui_right") or GameState.joy_event_matches_action(p_num, event, &"right"):
		_move_step(i, 1)
	elif _pressed(event, prefix + "jump", allow_ui_keys, &"ui_up") or GameState.joy_event_matches_action(p_num, event, &"jump"):
		_move_step(i, -COLUMNS)
	elif _pressed(event, prefix + "crouch", allow_ui_keys, &"ui_down") or GameState.joy_event_matches_action(p_num, event, &"crouch"):
		_move_step(i, COLUMNS)
	elif event.is_action_pressed(prefix + "light") or event.is_action_pressed(prefix + "heavy") \
			or GameState.joy_event_matches_action(p_num, event, &"light") \
			or GameState.joy_event_matches_action(p_num, event, &"heavy") \
			or (allow_ui_keys and event.is_action_pressed(&"ui_accept")):
		_lock(i)


func _is_card_navigable(idx: int) -> bool:
	if idx < 0 or idx >= _cards.size():
		return false
	var w := _cards[idx].warrior
	if w == null:
		return false
	if w.is_boss and not GameState.gods_selectable():
		return false
	if w.is_dev and not GameState.cheat_dev_active:
		return false
	return true


func _move_step(i: int, step: int) -> void:
	var total := _cards.size()
	if total <= 0:
		return
	var next_idx: int = (int(_cursor[i]) + step + total * 4) % total
	for _attempt in total:
		if _is_card_navigable(next_idx):
			_move(i, next_idx)
			return
		var s := 1 if step > 0 else -1
		next_idx = (next_idx + s + total) % total


## Secret code: type "Husshusshuss" in 2P Versus or 3v3 Tag Team to reveal the 5 Secret Dev Character boxes!
func _feed_dev_code(event: InputEvent) -> bool:
	if not (event is InputEventKey) or not GameState.dev_selectable() or GameState.cheat_dev_active:
		return false
	var kc := (event as InputEventKey).keycode
	if kc < KEY_A or kc > KEY_Z:
		return false
	var ch := char(kc - KEY_A + ord("a"))
	var candidate := _dev_code_buffer + ch
	if DEV_CODE.begins_with(candidate):
		_dev_code_buffer = candidate
	elif DEV_CODE.begins_with(ch):
		_dev_code_buffer = ch
	else:
		_dev_code_buffer = ""
		return false
	if _dev_code_buffer == DEV_CODE:
		GameState.cheat_dev_active = true
		# Clear any accidental lock-in from typing 'U' while entering the code
		_locked[0] = false
		_locked[1] = false
		(_tag_draft[0] as Array).clear()
		(_tag_draft[1] as Array).clear()
		# Shift mortal & god grids slightly upward to cleanly display the secret 5-box Dev Roster row
		_mortal_grid.offset_bottom = 488.0
		for dev_w in GameState.dev_roster:
			var card := CARD_SCENE.instantiate() as WarriorCard
			_dev_grid.add_child(card)
			card.setup(dev_w, true)
			_cards.append(card)
		_dev_header.visible = true
		_dev_grid.visible = true
		if GameState.is_arcade() or GameState.is_god_rush() or GameState.is_survival():
			_dev_header.text = "SECRET ADMIN ROSTER   ADDED TO ENEMY POOL"
		_layout_roster_grids()
		AudioManager.play_sfx(&"special_ready", 2.5)
		_backdrop.trigger_lock_flash(0)
		_backdrop.trigger_lock_flash(1)
		_refresh(true)
		return true
	# Swallow U/S/H while mid-code so typing Husshusshuss never selects a fighter or moves cursor!
	return _dev_code_buffer.length() >= 1


## Secret code: type 0926 on character select to play every god for this one game.
func _feed_god_code(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var kev := event as InputEventKey
	if not kev.pressed or kev.echo:
		return
	var key := kev.keycode
	var digit := -1
	if key >= KEY_0 and key <= KEY_9:
		digit = key - KEY_0
	elif key >= KEY_KP_0 and key <= KEY_KP_9:
		digit = key - KEY_KP_0
	else:
		return
	_cheat_buffer = (_cheat_buffer + str(digit)).right(GOD_CODE.length())
	if _cheat_buffer == GOD_CODE and not GameState.cheat_gods_active:
		GameState.cheat_gods_active = true
		_gods_header.visible = true
		_gods_grid.visible = true
		_layout_roster_grids()
		for node in _gods_grid.get_children():
			var card := node as WarriorCard
			if card != null:
				card.setup(card.warrior, GameState.is_warrior_unlocked(card.warrior))
		_gods_header.text = "MYTHIC GODS   ALL UNLOCKED  (THIS MATCH ONLY)"
		AudioManager.play_sfx(&"special_ready")
		_refresh(false)


func _pressed(event: InputEvent, action: String, arcade: bool, ui_action: StringName) -> bool:
	return event.is_action_pressed(action) or (arcade and event.is_action_pressed(ui_action))


func _move(i: int, index: int) -> void:
	_cursor[i] = index
	AudioManager.play_sfx(&"ui_move")
	_refresh(true, i)


func _lock(i: int) -> void:
	var card := _cards[_cursor[i]]
	if not card.is_unlocked:
		get_viewport().set_input_as_handled()
		AudioManager.play_sfx(&"ui_back")
		card.trigger_deny_shake()
		return
	get_viewport().set_input_as_handled()
	if GameState.is_tag_team():
		var draft: Array = _tag_draft[i]
		if card.warrior in draft:
			AudioManager.play_sfx(&"ui_back")
			card.trigger_deny_shake()
			return
		draft.append(card.warrior)
		AudioManager.play_sfx(&"ui_confirm")
		AudioManager.play_pick_voice(card.warrior.id)
		_backdrop.trigger_lock_flash(i)
		if draft.size() >= 3:
			_locked[i] = true
			_play_hero_lock_flex(i)
		_refresh(false)
		if _locked[0] and _locked[1]:
			_skip_announcer = false
			_starting = true
			await get_tree().create_timer(0.32).timeout
			if _skip_announcer: return
			await AudioManager.wait_pick_voice_done()
			if _skip_announcer: return
			_starting = false
			_open_stage_select()
		return

	_locked[i] = true
	AudioManager.play_sfx(&"ui_confirm")
	AudioManager.play_pick_voice(card.warrior.id)
	_backdrop.trigger_lock_flash(i)
	_play_hero_lock_flex(i)
	_refresh(false)
	if GameState.is_single_pick_mode():
		_skip_announcer = false
		_starting = true
		await get_tree().create_timer(0.32).timeout
		if not _skip_announcer:
			await AudioManager.wait_pick_voice_done()
		_starting = false
		warrior_selected.emit(1, _cards[_cursor[0]].warrior)
	elif _locked[0] and _locked[1]:
		_skip_announcer = false
		_starting = true
		await get_tree().create_timer(0.32).timeout
		if _skip_announcer: return
		await AudioManager.wait_pick_voice_done()
		if _skip_announcer: return
		_starting = false
		_open_stage_select()


func _open_stage_select() -> void:
	_picking_stage = true
	_stage_overlay.visible = true
	_stage_overlay.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_stage_overlay, "modulate:a", 1.0, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_update_stage_preview(true)
	_refresh(false)


func _play_hero_lock_flex(i: int) -> void:
	var spr := _hero_sprites[i]
	if spr.sprite_frames != null:
		var flex_anim := &"victory" if spr.sprite_frames.has_animation(&"victory") else &"heavy"
		if spr.sprite_frames.has_animation(flex_anim):
			spr.play(flex_anim)
	var rdy := _hero_ready[i]
	rdy.visible = true
	rdy.scale = Vector2(1.45, 0.80)
	var tw := create_tween()
	tw.tween_property(rdy, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _handle_stage_input(event: InputEvent) -> void:
	var count: int = GameState.STAGE_ORDER.size()
	var moved := false
	if event.is_action_pressed(&"p1_left") or event.is_action_pressed(&"p2_left") or event.is_action_pressed(&"ui_left"):
		_stage_index = (_stage_index - 1 + count) % count
		moved = true
	elif event.is_action_pressed(&"p1_right") or event.is_action_pressed(&"p2_right") or event.is_action_pressed(&"ui_right"):
		_stage_index = (_stage_index + 1) % count
		moved = true
	elif event.is_action_pressed(&"p1_jump") or event.is_action_pressed(&"p2_jump") or event.is_action_pressed(&"ui_up"):
		_stage_index = (_stage_index - STAGE_COLS + count) % count
		moved = true
	elif event.is_action_pressed(&"p1_crouch") or event.is_action_pressed(&"p2_crouch") or event.is_action_pressed(&"ui_down"):
		_stage_index = (_stage_index + STAGE_COLS) % count
		moved = true
	elif event.is_action_pressed(&"p1_block") or event.is_action_pressed(&"p2_block") or event.is_action_pressed(&"p1_seize") or event.is_action_pressed(&"p2_seize") or event.is_action_pressed(&"menu_back") or GameState.joy_event_matches_action(1, event, &"seize") or GameState.joy_event_matches_action(2, event, &"seize"):
		_picking_stage = false
		_locked = [false, false]
		if GameState.is_tag_team():
			for side in 2:
				if not (_tag_draft[side] as Array).is_empty():
					(_tag_draft[side] as Array).pop_back()
		AudioManager.play_sfx(&"ui_back")
		_refresh(false)
		return
	elif event.is_action_pressed(&"p1_light") or event.is_action_pressed(&"p2_light") \
			or event.is_action_pressed(&"p1_heavy") or event.is_action_pressed(&"p2_heavy") \
			or event.is_action_pressed(&"ui_accept"):
		_starting = true
		get_viewport().set_input_as_handled()
		AudioManager.play_sfx(&"ui_confirm")
		await AudioManager.wait_pick_voice_done()
		GameState.set_versus_stage(GameState.STAGE_ORDER[_stage_index])
		if GameState.is_tag_team():
			var t1: Array[WarriorData] = []
			var t2: Array[WarriorData] = []
			for w in (_tag_draft[0] as Array): t1.append(w as WarriorData)
			for w in (_tag_draft[1] as Array): t2.append(w as WarriorData)
			GameState.on_tag_teams_selected(t1, t2)
		else:
			warrior_selected.emit(1, _cards[_cursor[0]].warrior)
			warrior_selected.emit(2, _cards[_cursor[1]].warrior)
		return
	if moved:
		AudioManager.play_sfx(&"ui_move")
		_update_stage_preview(false)


func _refresh(animate_slide: bool = false, moved_player: int = -1) -> void:
	var single_pick := GameState.is_single_pick_mode()
	for index in _cards.size():
		var p1 := 0
		var p2 := 0
		if _cursor[0] == index:
			p1 = 2 if _locked[0] else 1
		if not single_pick and _cursor[1] == index:
			p2 = 2 if _locked[1] else 1
		_cards[index].set_cursor(p1, p2)

	var c1 := _cards[_cursor[0]]
	var p1_tag := "TEAM 1 (%d/3)" % (_tag_draft[0] as Array).size() if GameState.is_tag_team() else "PLAYER 1"
	_update_hero_side(0, c1.warrior, c1.is_unlocked, p1_tag, animate_slide and (moved_player == -1 or moved_player == 0))
	if single_pick:
		_update_arcade_preview()
	else:
		var c2 := _cards[_cursor[1]]
		var p2_tag := "TRAINING DUMMY" if GameState.is_training() else ("TEAM 2 (%d/3)" % (_tag_draft[1] as Array).size() if GameState.is_tag_team() else "PLAYER 2")
		_update_hero_side(1, c2.warrior, c2.is_unlocked, p2_tag, animate_slide and (moved_player == -1 or moved_player == 1))

	if GameState.is_tag_team():
		for side in 2:
			var draft: Array = _tag_draft[side]
			var thumbs: Array = _tag_slot_thumbs[side]
			var lbls: Array = _tag_slot_labels[side]
			for s in 3:
				if s < draft.size():
					var w: WarriorData = draft[s]
					(thumbs[s] as TextureRect).texture = w.cutin_texture
					(lbls[s] as Label).visible = false
				else:
					(thumbs[s] as TextureRect).texture = null
					(lbls[s] as Label).visible = true

	_stage_overlay.visible = _picking_stage
	var dual_kb := GameState.is_dual_keyboard_active()
	if _picking_stage:
		_update_stage_preview()
		if dual_kb:
			_hint_label.text = "DUAL KEYBOARD  •  A / D STAGE     U / I FIGHT     P / BACKSPACE BACK"
		else:
			_hint_label.text = "LEFT / RIGHT  STAGE     F / K / ENTER  FIGHT     J / ' / BACKSPACE  BACK"
	elif single_pick:
		_hint_label.text = "WASD / ARROWS  SELECT     U / I / ENTER  FIGHT     BACKSPACE  MAIN MENU"
	elif GameState.is_training():
		_hint_label.text = "WASD / ARROWS  CHOOSE %s     U / ENTER  CONFIRM     P / BACKSPACE  BACK" % ("DUMMY" if _locked[0] else "YOUR FIGHTER")
	elif GameState.is_tag_team():
		if dual_kb:
			_hint_label.text = "DUAL KEYBOARD  •  BOTH P1 & P2: WASD + U/I (P UNDO)  •  DRAFT 3 WARRIORS EACH!"
		else:
			_hint_label.text = "P1: WASD + U/I (P UNDO)   •   P2: ARROWS + K/L (' UNDO)   •   DRAFT 3 WARRIORS EACH!"
	else:
		if dual_kb:
			_hint_label.text = "DUAL KEYBOARD ACTIVE  •  BOTH P1 & P2: WASD + U/I (P BACK)"
		else:
			_hint_label.text = "P1: WASD + U/I (P BACK)        P2: ARROWS + K/L OR NUM1/2 (' / NUM0 BACK)"


func _update_hero_side(i: int, warrior: WarriorData, unlocked: bool, tag_text: String, slide_in: bool) -> void:
	var is_p2 := (i == 1)
	if i == 0:
		_backdrop.p1_accent = warrior.accent_color if unlocked else Color(0.55, 0.22, 0.22)
	else:
		_backdrop.p2_accent = warrior.accent_color if unlocked else Color(0.55, 0.22, 0.22)

	_hero_tags[i].text = tag_text
	_hero_locks[i].visible = not unlocked
	_hero_ready[i].visible = _locked[i] and unlocked

	var bust := _hero_busts[i]
	bust.texture = warrior.cutin_texture
	bust.modulate = Color(0.06, 0.05, 0.09, 0.42) if not unlocked else Color(1.0, 1.0, 1.0, 0.36)
	if slide_in:
		var old_tw: Tween = _bust_tweens[i]
		if old_tw != null:
			old_tw.kill()
		var target_l := -36.0 if not is_p2 else 756.0
		var shift := -48.0 if not is_p2 else 48.0
		bust.offset_left = target_l + shift
		bust.offset_right = target_l + 560.0 + shift
		var tw := create_tween()
		tw.tween_property(bust, "offset_left", target_l, 0.22).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(bust, "offset_right", target_l + 560.0, 0.22).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		_bust_tweens[i] = tw

	var spr := _hero_sprites[i]
	if warrior.sprite_frames != null:
		spr.visible = true
		if spr.sprite_frames != warrior.sprite_frames:
			spr.sprite_frames = warrior.sprite_frames
		var anim := &"victory" if (_locked[i] and unlocked and spr.sprite_frames.has_animation(&"victory")) else &"idle"
		if spr.sprite_frames.has_animation(anim):
			if not unlocked:
				spr.play(&"idle")
				spr.pause()
				spr.frame = 0
			elif spr.animation != anim or not spr.is_playing():
				spr.play(anim)
		spr.modulate = Color(0.05, 0.04, 0.08, 0.92) if not unlocked else Color.WHITE
	else:
		spr.visible = false

	if not unlocked:
		_set_hero_name(i, "LOCKED GOD")
		_hero_subs[i].text = GameState.god_unlock_hint(warrior.id).replace("\n", "  ").to_upper()
		_tween_stat_bars(i, [0, 0, 0], Color(0.55, 0.28, 0.24))
		return

	_set_hero_name(i, warrior.display_name.to_upper())
	_hero_subs[i].text = "%s   %s" % [warrior.homeland.to_upper(), warrior.special_name.to_upper()]
	_tween_stat_bars(i, [warrior.damage_rating, warrior.reach_rating, warrior.speed_rating], warrior.accent_color.lerp(Color(1.0, 0.84, 0.30), 0.55))


func _update_arcade_preview() -> void:
	var pool := GameState.bosses if GameState.is_god_rush() else GameState.roster
	var rival: WarriorData = pool[_arcade_preview_idx % maxi(pool.size(), 1)]
	_backdrop.p2_accent = Color(0.95, 0.72, 0.22) if GameState.is_god_rush() else Color(0.88, 0.26, 0.22)
	if GameState.is_god_rush():
		_hero_tags[1].text = "GOD RUSH GAUNTLET"
		_set_hero_name(1, "4 MYTHIC GODS")
		_hero_subs[1].text = "ANUBIS  •  SUSANOO  •  THOR  •  ZEUS"
	elif GameState.is_survival():
		_hero_tags[1].text = "ENDLESS SURVIVAL"
		_set_hero_name(1, "ONE LIFE")
		_hero_subs[1].text = "BEST STREAK: %d   •   +30%% HP HEAL PER WIN" % GameState.survival_best_streak
	else:
		_hero_tags[1].text = "ARCADE GAUNTLET"
		_set_hero_name(1, "8 CHALLENGERS")
		_hero_subs[1].text = "5 MORTALS   2 GODS   FINAL BOSS ZEUS"
	_hero_locks[1].visible = false
	_hero_ready[1].visible = false
	_hero_busts[1].texture = rival.cutin_texture
	_hero_busts[1].modulate = Color(0.08, 0.06, 0.12, 0.32)
	var spr := _hero_sprites[1]
	if rival.sprite_frames != null:
		spr.visible = true
		spr.sprite_frames = rival.sprite_frames
		if spr.sprite_frames.has_animation(&"idle"):
			spr.play(&"idle")
		spr.modulate = Color(0.08, 0.07, 0.14, 0.85)
	_tween_stat_bars(1, [4, 4, 4], Color(0.85, 0.30, 0.24))


func _tween_stat_bars(i: int, ratings: Array, col: Color) -> void:
	var is_p2 := (i == 1)
	var left_x := 26.0 if not is_p2 else 914.0
	var right_x := 366.0 if not is_p2 else 1254.0
	var fills: Array = _stat_fills[i]
	for idx in 3:
		var fill: ColorRect = fills[idx]
		fill.color = col
		var ratio := clampf(float(ratings[idx]) / 5.0, 0.04, 1.0)
		var bar_w := 206.0 * ratio
		var tw := create_tween()
		if not is_p2:
			tw.tween_property(fill, "offset_right", left_x + 50.0 + bar_w, 0.18).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		else:
			tw.tween_property(fill, "offset_left", right_x - 50.0 - bar_w, 0.18).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)


func _update_stage_preview(immediate: bool = false) -> void:
	var total: int = GameState.STAGE_ORDER.size()
	var stage_id: StringName = GameState.STAGE_ORDER[_stage_index]
	var w1: WarriorData = _cards[_cursor[0]].warrior
	var w2: WarriorData = _cards[_cursor[1]].warrior
	if GameState.is_tag_team():
		var d0: Array = _tag_draft[0]
		var d1: Array = _tag_draft[1]
		if not d0.is_empty():
			w1 = d0[0] as WarriorData
		if not d1.is_empty():
			w2 = d1[0] as WarriorData

	_stage_p1_thumb.texture = w1.cutin_texture
	_stage_p2_thumb.texture = w2.cutin_texture
	var mu_txt := ("TEAM %s   VS   TEAM %s" % [w1.display_name.to_upper(), w2.display_name.to_upper()]) if GameState.is_tag_team() else ("%s   VS   %s" % [w1.display_name.to_upper(), w2.display_name.to_upper()])
	HudElements.fit_label_text(_stage_matchup_lbl, mu_txt, 520.0, 16, 11)

	_stage_counter_lbl.text = "STAGE   %02d / %02d" % [_stage_index + 1, total]
	_stage_name_lbl.text = GameState.stage_name(stage_id).to_upper()
	_stage_meta_lbl.text = String(STAGE_META.get(stage_id, "GUNAROK BATTLEFIELD"))

	# Crisp editorial slide-in on Stage Nameplate when switching stages
	if not immediate:
		_stage_name_lbl.offset_left = 18.0
		_stage_name_lbl.modulate.a = 0.0
		var ntw := create_tween()
		ntw.tween_property(_stage_name_lbl, "offset_left", 44.0, 0.18).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		ntw.parallel().tween_property(_stage_name_lbl, "modulate:a", 1.0, 0.14)

	# Smooth panoramic background crossfade on stage change
	var next_tex: Texture2D = _stage_textures.get(stage_id, null)
	if immediate or _stage_bg_cur.texture == null:
		_stage_bg_cur.texture = next_tex
		_stage_bg_next.modulate.a = 0.0
	else:
		if _stage_bg_tween != null:
			_stage_bg_tween.kill()
		_stage_bg_next.texture = next_tex
		_stage_bg_next.modulate.a = 0.0
		_stage_bg_tween = create_tween()
		_stage_bg_tween.tween_property(_stage_bg_next, "modulate:a", 1.0, 0.24)
		_stage_bg_tween.tween_callback(func() -> void:
			_stage_bg_cur.texture = next_tex
			_stage_bg_next.modulate.a = 0.0
		)

	# Update 5-Slot Depth Showcase Carousel (-2, -1, ACTIVE, +1, +2)
	for slot in 5:
		var offset_i := slot - 2
		var idx := (_stage_index + offset_i + total) % total
		var sid: StringName = GameState.STAGE_ORDER[idx]
		_carousel_imgs[slot].texture = _stage_textures.get(sid, null)
		_carousel_lbls[slot].text = GameState.stage_name(sid).to_upper()
		var ht1 := Balance.home_turf_for(sid, w1.id)
		var ht2 := Balance.home_turf_for(sid, w2.id)
		_carousel_turfs[slot].visible = (not ht1.is_empty()) or (not ht2.is_empty())
		if slot == 2 and not immediate:
			var mid_card := _carousel_cards[2]
			mid_card.scale = Vector2(0.92, 0.92)
			var ctw := create_tween()
			ctw.tween_property(mid_card, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var t1 := Balance.home_turf_for(stage_id, w1.id)
	var t2 := Balance.home_turf_for(stage_id, w2.id)
	var notes: Array[String] = []
	if not t1.is_empty():
		notes.append("P1 %s HOME TURF  (%s)" % [w1.display_name.to_upper(), String(t1.get("desc", "")).to_upper()])
	if not t2.is_empty():
		notes.append("P2 %s HOME TURF  (%s)" % [w2.display_name.to_upper(), String(t2.get("desc", "")).to_upper()])
	var has_any := not notes.is_empty()
	_stage_turf_icon.visible = has_any
	_stage_turf_lbl.text = "   |   ".join(notes) if has_any else "NEUTRAL BATTLEFIELD"
	_stage_turf_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42) if has_any else Color(0.76, 0.78, 0.84))


class SelectBackdrop extends Control:
	var p1_accent := Color(0.35, 0.78, 1.0)
	var p2_accent := Color(1.0, 0.45, 0.22)
	var _p1_cur := Color(0.35, 0.78, 1.0)
	var _p2_cur := Color(1.0, 0.45, 0.22)
	var p1_locked_pulse := 0.0
	var p2_locked_pulse := 0.0
	var _time := 0.0
	var _embers: Array[Dictionary] = []
	var _rng := RandomNumberGenerator.new()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rng.seed = 20261129
		for i in 56:
			_embers.append({
				"pos": Vector2(_rng.randf_range(0.0, 1280.0), _rng.randf_range(0.0, 720.0)),
				"vel": Vector2(_rng.randf_range(-18.0, 18.0), _rng.randf_range(-58.0, -18.0)),
				"sz": _rng.randf_range(2.0, 4.5),
				"ph": _rng.randf_range(0.0, TAU),
				"gold": (i % 3 != 0),
			})

	func trigger_lock_flash(player_idx: int) -> void:
		if player_idx == 0:
			p1_locked_pulse = 1.0
		else:
			p2_locked_pulse = 1.0

	func _process(delta: float) -> void:
		_time += delta
		_p1_cur = _p1_cur.lerp(p1_accent, clampf(delta * 7.5, 0.0, 1.0))
		_p2_cur = _p2_cur.lerp(p2_accent, clampf(delta * 7.5, 0.0, 1.0))
		p1_locked_pulse = maxf(0.0, p1_locked_pulse - delta * 2.4)
		p2_locked_pulse = maxf(0.0, p2_locked_pulse - delta * 2.4)
		for e in _embers:
			var p: Vector2 = e["pos"]
			var v: Vector2 = e["vel"]
			var ph: float = float(e["ph"])
			p.x += (v.x + sin(_time * 1.9 + ph) * 14.0) * delta
			p.y += v.y * delta
			if p.y < -12.0:
				p.y = 732.0
				p.x = _rng.randf_range(0.0, 1280.0)
			if p.x < -12.0:
				p.x = 1292.0
			elif p.x > 1292.0:
				p.x = -12.0
			e["pos"] = p
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.03, 0.032, 0.055, 0.72))
		for i in 5:
			var t0 := float(i) / 5.0
			var a := (1.0 - t0) * (1.0 - t0) * 0.55
			draw_rect(Rect2(0.0, t0 * 110.0, w, 24.0), Color(0.015, 0.015, 0.025, a))
			draw_rect(Rect2(0.0, h - 130.0 + t0 * 130.0, w, 28.0), Color(0.015, 0.015, 0.025, (t0 + 0.2) * 0.48))

		var breath := 0.5 + 0.5 * sin(_time * 1.8)
		var p1_beam := PackedVector2Array([
			Vector2(0.0, 0.0), Vector2(490.0, 0.0), Vector2(310.0, h), Vector2(0.0, h),
		])
		var p1_a := 0.14 + 0.05 * breath + p1_locked_pulse * 0.24
		draw_polygon(p1_beam, PackedColorArray([
			Color(_p1_cur.r, _p1_cur.g, _p1_cur.b, p1_a),
			Color(_p1_cur.r, _p1_cur.g, _p1_cur.b, 0.0),
			Color(_p1_cur.r, _p1_cur.g, _p1_cur.b, 0.0),
			Color(_p1_cur.r, _p1_cur.g, _p1_cur.b, p1_a * 0.55),
		]))
		var p2_beam := PackedVector2Array([
			Vector2(w - 490.0, 0.0), Vector2(w, 0.0), Vector2(w, h), Vector2(w - 310.0, h),
		])
		var p2_a := 0.14 + 0.05 * (1.0 - breath) + p2_locked_pulse * 0.24
		draw_polygon(p2_beam, PackedColorArray([
			Color(_p2_cur.r, _p2_cur.g, _p2_cur.b, 0.0),
			Color(_p2_cur.r, _p2_cur.g, _p2_cur.b, p2_a),
			Color(_p2_cur.r, _p2_cur.g, _p2_cur.b, p2_a * 0.55),
			Color(_p2_cur.r, _p2_cur.g, _p2_cur.b, 0.0),
		]))

		var c := Vector2(w * 0.5, 224.0)
		pass # clean studio backdrop
		pass
		pass
		for s in 8:
			var ang := _time * 0.18 + float(s) * TAU / 8.0
			var d := Vector2(cos(ang), sin(ang))
			draw_line(c + d * 124.0, c + d * 176.0, Color(0.96, 0.80, 0.36, 0.12), 1.4, true)

		_draw_pedestal(Vector2(212.0, 396.0), _p1_cur, p1_locked_pulse)
		_draw_pedestal(Vector2(w - 212.0, 396.0), _p2_cur, p2_locked_pulse)

		draw_line(Vector2(w * 0.5 + 32.0, 88.0), Vector2(w * 0.5 - 32.0, 352.0), Color(0.96, 0.78, 0.32, 0.22), 2.0, true)

		for e in _embers:
			var ep: Vector2 = e["pos"]
			var sz: float = float(e["sz"])
			var ph: float = float(e["ph"])
			var tw := 0.55 + 0.45 * sin(_time * 4.5 + ph)
			var col := Color(1.0, 0.80, 0.34, 0.58 * tw) if bool(e["gold"]) else Color(0.86, 0.92, 1.0, 0.32 * tw)
			draw_rect(Rect2(floorf(ep.x), floorf(ep.y), sz, sz), col)

	func _draw_pedestal(center: Vector2, accent: Color, lock_flash: float) -> void:
		var pulse := 0.5 + 0.5 * sin(_time * 3.2)
		draw_set_transform(center, 0.0, Vector2(1.0, 0.26))
		draw_circle(Vector2.ZERO, 128.0 + pulse * 6.0, Color(accent.r, accent.g, accent.b, 0.13 + lock_flash * 0.32))
		draw_arc(Vector2.ZERO, 114.0, 0.0, TAU, 44, Color(0.94, 0.74, 0.28, 0.52 + pulse * 0.20), 3.0, true)
		draw_arc(Vector2.ZERO, 88.0, _time * 0.8, _time * 0.8 + PI * 1.4, 32, Color(accent.r, accent.g, accent.b, 0.68), 2.2, true)
		if lock_flash > 0.0:
			draw_arc(Vector2.ZERO, 114.0 + (1.0 - lock_flash) * 90.0, 0.0, TAU, 36, Color(1.0, 0.94, 0.62, lock_flash * 0.90), 5.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


class StageCinemaScrim extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var h := size.y
		# Subtle top vignette for header readability (no hard black rectangle!)
		draw_polygon(
			PackedVector2Array([Vector2(0.0, 0.0), Vector2(w, 0.0), Vector2(w, 120.0), Vector2(0.0, 120.0)]),
			PackedColorArray([
				Color(0.015, 0.016, 0.028, 0.72), Color(0.015, 0.016, 0.028, 0.72),
				Color(0.015, 0.016, 0.028, 0.0), Color(0.015, 0.016, 0.028, 0.0),
			])
		)
		# Smooth bottom-half gradient so Stage Nameplate & Carousel pop cleanly against any bright sky/snow!
		draw_polygon(
			PackedVector2Array([Vector2(0.0, 270.0), Vector2(w, 270.0), Vector2(w, h), Vector2(0.0, h)]),
			PackedColorArray([
				Color(0.015, 0.016, 0.028, 0.0), Color(0.015, 0.016, 0.028, 0.0),
				Color(0.015, 0.016, 0.028, 0.92), Color(0.015, 0.016, 0.028, 0.92),
			])
		)
		# Razor-sharp gold accent divider behind Stage Nameplate
		draw_line(Vector2(44.0, 342.0), Vector2(44.0, 474.0), Color(0.96, 0.78, 0.28, 0.85), 3.0)
