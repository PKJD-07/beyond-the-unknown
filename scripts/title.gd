extends Control
## Title screen (the main scene). Start begins a new run, Quit closes the game.
## Art: put an image on the Background TextureRect; Placeholder is the colour behind it.

@onready var _start: Button = $Center/Box/Buttons/Start
@onready var _quit: Button = $Center/Box/Buttons/Quit


func _ready() -> void:
	AudioHooks.ensure_music()  # bgm plays here too (restarts after a game over)
	_start.pressed.connect(GameManager.start_run)
	_quit.pressed.connect(get_tree().quit)
	_start.grab_focus()  # so Enter presses Start right away
