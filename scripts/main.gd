extends Node2D
## Main station scene. Rooms, monster, exit and HUD are all set up in
## main.tscn; this script picks the risky trap doors, sets the darkness
## and handles restarting.

## 0 = no darkness, 1 = pitch black. 0.75 leaves the deck at about 25 % brightness.
@export_range(0.0, 1.0) var darkness_strength := 0.75

@onready var _darkness: CanvasModulate = $Darkness  # tints the whole world (not the HUD)


## Children are ready before their parent, so every trap door exists here.
func _ready() -> void:
	GameManager.pick_risky_doors()
	_darkness.color = _darkness_color()


## Grey at (1 - strength) brightness, with a bit more blue so it feels cold.
func _darkness_color() -> Color:
	var brightness := 1.0 - darkness_strength
	return Color(brightness * 0.9, brightness * 0.95, brightness * 1.25)


## R restarts (start_run resets GameManager, then reloads this scene).
## F8 toggles the darkness, only in demo mode and only in a debug build.
func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_R:
		GameManager.start_run()
	elif event.keycode == KEY_F8 and GameManager.DEMO_MODE and OS.is_debug_build():
		_darkness.visible = not _darkness.visible  # a hidden CanvasModulate has no effect
