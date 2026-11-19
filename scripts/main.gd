extends Node2D
## Main station scene. Rooms, monster, exit and HUD are all set up in
## main.tscn; this script only handles restarting.


## R restarts: reset GameManager first, then reload the scene.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		GameManager.start_new_game()
		get_tree().reload_current_scene()
