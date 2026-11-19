extends CanvasLayer
## Esc pauses the game (get_tree().paused). pause_menu.tscn sets this node's
## process_mode to Always, so it still gets input and its buttons work while paused.
## Art: put an image on the Background TextureRect.

@onready var _resume: Button = $Center/Panel/Box/Resume
@onready var _restart: Button = $Center/Panel/Box/Restart
@onready var _title: Button = $Center/Panel/Box/Title


func _ready() -> void:
	visible = false
	_resume.pressed.connect(_unpause)
	_restart.pressed.connect(GameManager.start_run)  # also unpauses
	_title.pressed.connect(GameManager.go_to_title)  # also unpauses


## Esc: pause, or resume if already paused. No pausing on the end screens.
func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause"):
		return
	if GameManager.tutorial_open:
		return  # the tutorial panel closes itself on Esc; no pause menu on top of it
	if visible:
		_unpause()
	elif not GameManager.is_over:
		_pause()
	get_viewport().set_input_as_handled()


func _pause() -> void:
	get_tree().paused = true
	visible = true
	_resume.grab_focus()  # so Enter works without the mouse


func _unpause() -> void:
	get_tree().paused = false
	visible = false
