extends CanvasLayer
## Game over screen, in main.tscn. Hidden until GameManager says we lost.
## Art: put an image on the Background TextureRect; Dim is the dark overlay behind it.

@onready var _reason: Label = $Center/Box/Reason
@onready var _stats: Label = $Center/Box/Stats
@onready var _restart: Button = $Center/Box/Buttons/Restart
@onready var _title: Button = $Center/Box/Buttons/Title


func _ready() -> void:
	visible = false
	GameManager.game_over.connect(_on_game_over)
	_restart.pressed.connect(GameManager.start_run)
	_title.pressed.connect(GameManager.go_to_title)


func _on_game_over(won: bool, reason: String) -> void:
	if won:
		return  # win_screen.gd handles that
	_reason.text = reason
	_stats.text = "Time %s    Total deaths %d" % [GameManager.play_time_text(), GameManager.total_deaths]
	visible = true
	_restart.grab_focus()  # so Enter works without the mouse
