extends Control
## AAA Game Over screen when the player runs out of continues.

@onready var card: PanelContainer = $Center/Card
@onready var line_label: Label = $Center/Card/Margin/VBox/Line
@onready var score_label: Label = $Center/Card/Margin/VBox/Score
@onready var continue_button: Button = $Center/Card/Margin/VBox/ContinueButton


func _ready() -> void:
	card.add_theme_stylebox_override("panel", UiStyle.make_panel_box(Color(0.08, 0.03, 0.04, 0.94), Color(0.92, 0.28, 0.22, 0.95), 12))
	var rival: WarriorData = GameState.current_opponent()
	line_label.text = "Your run ended at Match %d of %d against %s." % [GameState.ladder_step + 1, GameState.LADDER.size(), rival.display_name]
	score_label.text = "FINAL SCORE   %d" % GameState.score
	UiStyle.style_button(continue_button, 24)
	continue_button.pressed.connect(_on_continue_pressed)
	continue_button.grab_focus.call_deferred()
	AudioManager.play_sfx(&"lose")


func _on_continue_pressed() -> void:
	AudioManager.play_sfx(&"ui_confirm")
	GameState.open_character_select()
