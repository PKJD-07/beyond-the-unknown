extends CanvasLayer
## Game over screen, in main.tscn. Hidden until GameManager says we lost.
## Background = art/ui/game_over_bg.png (it already says "IT FOUND YOU" and "press R").
## A small panel at the bottom shows the reason, time and deaths, plus Restart / Title.
## R restarts: main.gd handles that key, here and during play.

@onready var _stats: Label = $Screen/Panel/Row/Stats
@onready var _restart: Button = $Screen/Panel/Row/Restart
@onready var _title: Button = $Screen/Panel/Row/Title


func _ready() -> void:
	visible = false
	GameManager.game_over.connect(_on_game_over)
	_restart.pressed.connect(GameManager.start_run)
	_title.pressed.connect(GameManager.go_to_title)


func _on_game_over(won: bool, reason: String) -> void:
	if won:
		return  # win_screen.gd handles that
	_stats.text = "%s    Time %s    Deaths %d" % [
		reason, GameManager.play_time_text(), GameManager.total_deaths]
	visible = true
	_restart.grab_focus()  # so Enter works without the mouse
