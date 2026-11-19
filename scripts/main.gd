extends Node2D
## Main station scene. Rooms, monster, exit and HUD are all set up in
## main.tscn; this script picks the risky trap doors, sets the darkness,
## spawns the second monster and handles restarting.

const CREATURE_SCENE := preload("res://scenes/creature.tscn")

## 0 = no darkness, 1 = pitch black. 0.75 leaves the deck at about 25 % brightness.
@export_range(0.0, 1.0) var darkness_strength := 0.75

@onready var _darkness: CanvasModulate = $Darkness  # tints the whole world (not the HUD)
@onready var _actors: Node2D = $Actors  # player and monsters (y-sorted)


## Children are ready before their parent, so every trap door exists here.
func _ready() -> void:
	GameManager.pick_risky_doors()
	_darkness.color = _darkness_color()
	# Deferred: the cell pickup happens in a physics callback, where we can't add a body.
	GameManager.second_creature_woke.connect(_spawn_second_creature, CONNECT_DEFERRED)


## 2nd cell collected: a second, slower monster appears at the spawn farthest
## from the player and waits a moment before chasing.
## Restart reloads this scene, so the second monster is gone again.
func _spawn_second_creature() -> void:
	var creature := CREATURE_SCENE.instantiate() as Creature
	creature.speed_factor = GameManager.SECOND_CREATURE_SPEED_FACTOR
	_actors.add_child(creature)
	creature.global_position = _spawn_farthest_from_player()
	creature.wake(GameManager.SECOND_CREATURE_WAIT_SECONDS)


## The creature_spawn marker farthest from the player.
func _spawn_farthest_from_player() -> Vector2:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var best := Vector2.ZERO
	var best_distance := -1.0
	for spawn in get_tree().get_nodes_in_group("creature_spawn"):
		var marker := spawn as Node2D
		var distance := marker.global_position.distance_to(player.global_position)
		if distance > best_distance:
			best_distance = distance
			best = marker.global_position
	return best


## Grey at (1 - strength) brightness, with a bit more blue so it feels cold.
func _darkness_color() -> Color:
	var brightness := 1.0 - darkness_strength
	return Color(brightness * 0.9, brightness * 0.95, brightness * 1.25)


## R restarts (start_run resets GameManager, then reloads this scene).
## F7 gives all power cells, F8 toggles the darkness. Both only in demo mode
## and only in a debug build.
func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var debug_keys := GameManager.DEMO_MODE and OS.is_debug_build()
	if event.keycode == KEY_R:
		GameManager.start_run()
	elif event.keycode == KEY_F7 and debug_keys:
		_give_all_cells()
	elif event.keycode == KEY_F8 and debug_keys:
		_darkness.visible = not _darkness.visible  # a hidden CanvasModulate has no effect


## Debug: collect every cell still in the level, as if the player touched it.
## collect_cell() sends the same signals (HUD, second monster, exit unlock).
func _give_all_cells() -> void:
	for node in get_tree().get_nodes_in_group("power_cell"):
		var cell := node as PowerCell
		if not cell.is_taken() and GameManager.cells < GameManager.CELLS_TO_EXIT:
			GameManager.collect_cell()
			cell.queue_free()  # gone from the level and the minimap
	# In case the level has fewer cells than needed.
	while GameManager.cells < GameManager.CELLS_TO_EXIT and not GameManager.is_over:
		GameManager.collect_cell()
