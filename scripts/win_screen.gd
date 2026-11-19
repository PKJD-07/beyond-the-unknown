extends CanvasLayer
## Win screen, in main.tscn. Hidden until GameManager says we escaped.
## Background = art/ui/win_bg.png (it says "YOU ESCAPED!" and a subtitle ending at y ~610).
## A small panel below the subtitle (from y 632) shows time, deaths and cells,
## Play again / Title, and a "Press any key to play again" line.
## Any key (Enter too) = Play again. The mouse can still click Title.

## Keys are ignored for this long after the screen opens, so a movement key
## pressed just as you reach the pod doesn't skip the screen.
const KEY_DELAY_SECONDS := 0.6

var _keys_ready := false

@onready var _stats: Label = $Screen/Panel/Box/Row/Stats
@onready var _play_again: Button = $Screen/Panel/Box/Row/PlayAgain
@onready var _title: Button = $Screen/Panel/Box/Row/Title


func _ready() -> void:
	visible = false
	GameManager.game_over.connect(_on_game_over)
	_play_again.pressed.connect(GameManager.start_run)
	_title.pressed.connect(GameManager.go_to_title)


## _input runs before the buttons and main.gd, so every key ends up here.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()  # nobody else gets this key
		if _keys_ready:
			GameManager.start_run()


func _on_game_over(won: bool, _reason: String) -> void:
	if not won:
		return  # game_over_screen.gd handles that
	_stats.text = "Time %s    Deaths %d    Cells %d/%d" % [
		GameManager.play_time_text(), GameManager.total_deaths,
		GameManager.cells, GameManager.CELLS_TO_EXIT]
	visible = true
	_play_again.grab_focus()  # shows which button the keys pick
	_keys_ready = false
	get_tree().create_timer(KEY_DELAY_SECONDS).timeout.connect(_on_key_delay_done)


func _on_key_delay_done() -> void:
	_keys_ready = true
