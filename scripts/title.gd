extends Control
## Title screen (the main scene). Start begins a new run, Quit closes the game.
## Background = art/ui/title_bg.png (the logo is in the image). Buttons use scenes/ui_theme.tres.

@onready var _start: Button = $Box/Buttons/Start
@onready var _quit: Button = $Box/Buttons/Quit


func _ready() -> void:
	AudioHooks.ensure_music()  # bgm plays here too (restarts after a game over)
	_start.pressed.connect(GameManager.start_run)
	_quit.pressed.connect(get_tree().quit)
	_start.grab_focus()  # so Enter presses Start right away
