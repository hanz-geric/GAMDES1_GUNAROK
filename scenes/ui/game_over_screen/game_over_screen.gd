extends Control
## AAA Game Over screen when the player runs out of continues.

@onready var card: PanelContainer = $Center/Card
@onready var line_label: Label = $Center/Card/Margin/VBox/Line
@onready var score_label: Label = $Center/Card/Margin/VBox/Score
@onready var continue_button: Button = $Center/Card/Margin/VBox/ContinueButton


func _ready() -> void:
	card.add_theme_stylebox_override("panel", UiStyle.make_plate_stylebox(Color(0.92, 0.28, 0.22), 0.95, 24.0, 12.0))
	var rival: WarriorData = GameState.current_opponent()
	line_label.text = "Your run ended at Match %d of %d against %s." % [GameState.ladder_step + 1, GameState.LADDER.size(), rival.display_name]
	score_label.text = "FINAL SCORE   %d" % GameState.score
	HudElements.apply_aaa_style(line_label, HudElements.studio_caps(), 14, 3, Vector2(1, 1))
	HudElements.apply_aaa_style(score_label, HudElements.kinetic_name(), 22, 5, Vector2(2, 2))
	UiStyle.style_button(continue_button, 24)
	continue_button.pressed.connect(_on_continue_pressed)
	continue_button.grab_focus.call_deferred()
	AudioManager.play_sfx(&"lose")


func _on_continue_pressed() -> void:
	AudioManager.play_sfx(&"ui_confirm")
	GameState.open_character_select()
