extends Node2D
## Main station scene. Rooms, creature, exit and UI are all set up in
## main.tscn; this script only handles restarting.


## R restarts, following the contract: reset the manager, then reload the scene.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		EncounterManager.start_new_game()
		get_tree().reload_current_scene()
