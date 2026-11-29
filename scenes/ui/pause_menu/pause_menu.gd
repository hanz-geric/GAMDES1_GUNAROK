class_name PauseMenu
extends CanvasLayer
## AAA In-Battle Tactical Pause Menu with live matchup header & full Move List.

signal resume_chosen
signal restart_chosen
signal menu_chosen

@onready var panel: PanelContainer = $Root/Panel
@onready var matchup_label: Label = $Root/Panel/MainHBox/LeftVBox/MatchupLabel
@onready var resume_button: Button = $Root/Panel/MainHBox/LeftVBox/ResumeButton
@onready var restart_button: Button = $Root/Panel/MainHBox/LeftVBox/RestartButton
@onready var menu_button: Button = $Root/Panel/MainHBox/LeftVBox/MenuButton


func _ready() -> void:
	visible = false
	for button: Button in [resume_button, restart_button, menu_button]:
		UiStyle.style_button(button, 22)
		button.focus_entered.connect(_on_focus_changed)
	resume_button.pressed.connect(_on_resume_pressed)
	restart_button.pressed.connect(_on_restart_pressed)
	menu_button.pressed.connect(_on_menu_pressed)


## Connected to Main.pause_pressed (GDD 8.5).
func open() -> void:
	var p1: WarriorData = GameState.picks[0]
	var opp: WarriorData = GameState.current_opponent()
	if p1 != null and opp != null:
		matchup_label.text = "%s   VS   %s" % [p1.display_name.to_upper(), opp.display_name.to_upper()]
	else:
		matchup_label.text = "GUNAROK ARENA"
	visible = true
	panel.modulate.a = 0.0
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(panel, "modulate:a", 1.0, 0.14)
	resume_button.grab_focus()
	AudioManager.play_sfx(&"ui_confirm")


func close() -> void:
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"menu_back"):
		get_viewport().set_input_as_handled()
		_on_resume_pressed()


func _on_focus_changed() -> void:
	if visible:
		AudioManager.play_sfx(&"ui_move")


func _on_resume_pressed() -> void:
	AudioManager.play_sfx(&"ui_back")
	resume_chosen.emit()


func _on_restart_pressed() -> void:
	AudioManager.play_sfx(&"ui_confirm")
	restart_chosen.emit()


func _on_menu_pressed() -> void:
	AudioManager.play_sfx(&"ui_back")
	menu_chosen.emit()
