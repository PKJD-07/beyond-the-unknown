extends CanvasLayer
## Win screen, in main.tscn. Hidden until GameManager says we escaped.
## Art: put an image on the Background TextureRect; Dim is the dark overlay behind it.

@onready var _stats: Label = $Center/Box/Stats
@onready var _play_again: Button = $Center/Box/Buttons/PlayAgain
@onready var _title: Button = $Center/Box/Buttons/Title


func _ready() -> void:
	visible = false
	GameManager.game_over.connect(_on_game_over)
	_play_again.pressed.connect(GameManager.start_run)
	_title.pressed.connect(GameManager.go_to_title)


func _on_game_over(won: bool, _reason: String) -> void:
	if not won:
		return  # game_over_screen.gd handles that
	_stats.text = "Time %s    Total deaths %d    Cells %d/%d" % [
		GameManager.play_time_text(), GameManager.total_deaths,
		GameManager.cells, GameManager.CELLS_TO_EXIT]
	visible = true
	_play_again.grab_focus()  # so Enter works without the mouse
