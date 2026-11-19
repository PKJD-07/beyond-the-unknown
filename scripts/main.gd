extends Node2D
## Main station scene. Rooms, monster, exit and HUD are all set up in
## main.tscn; this script picks the risky trap doors and handles restarting.


## Children are ready before their parent, so every trap door exists here.
func _ready() -> void:
	GameManager.pick_risky_doors()


## R restarts: reset GameManager first, then reload the scene.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		GameManager.start_new_game()
		get_tree().reload_current_scene()
