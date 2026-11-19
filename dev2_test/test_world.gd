extends Node2D
## Dev 2 temporary test world. Builds a tiny room in code so the encounter
## system can be played without Dev 1's scenes. Reference only, not shipped.
## Uses the real creature.tscn and exit_door.tscn, the same way Dev 1 will.

const PlayerScript := preload("res://dev2_test/test_player.gd")
const CreatureScene := preload("res://scenes/creature.tscn")
const ExitScene := preload("res://scenes/exit_door.tscn")

const ROOM_SIZE := Vector2(1280, 720)
const WALL_THICKNESS := 32.0
const WALL_COLOR := Color(0.25, 0.25, 0.3)

# Where the creature can appear. Corners of the room.
const SPAWN_POSITIONS: Array[Vector2] = [
	Vector2(150, 150), Vector2(1130, 150), Vector2(150, 570), Vector2(1130, 570),
]


func _ready() -> void:
	_build_walls()
	_build_inner_walls()
	_build_spawn_points()

	var player: CharacterBody2D = PlayerScript.new()
	player.position = ROOM_SIZE / 2
	add_child(player)

	var creature: CharacterBody2D = CreatureScene.instantiate()
	creature.position = SPAWN_POSITIONS[0]
	add_child(creature)

	var exit_door: Area2D = ExitScene.instantiate()
	exit_door.position = Vector2(1200, 360)
	add_child(exit_door)

	var hint := Label.new()
	hint.text = "Arrows: move   R: restart   (Dev 2 test world)"
	hint.position = Vector2(40, 36)
	add_child(hint)


## R restarts, following the contract: reset the manager, then reload the scene.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		EncounterManager.start_new_game()
		get_tree().reload_current_scene()


## Four walls around the room so the player can't walk off screen.
func _build_walls() -> void:
	var half := WALL_THICKNESS / 2
	_add_wall(Vector2(ROOM_SIZE.x / 2, half), Vector2(ROOM_SIZE.x, WALL_THICKNESS))               # top
	_add_wall(Vector2(ROOM_SIZE.x / 2, ROOM_SIZE.y - half), Vector2(ROOM_SIZE.x, WALL_THICKNESS)) # bottom
	_add_wall(Vector2(half, ROOM_SIZE.y / 2), Vector2(WALL_THICKNESS, ROOM_SIZE.y))               # left
	_add_wall(Vector2(ROOM_SIZE.x - half, ROOM_SIZE.y / 2), Vector2(WALL_THICKNESS, ROOM_SIZE.y)) # right


## A few obstacles so we can watch the creature slide along walls.
func _build_inner_walls() -> void:
	_add_wall(Vector2(420, 260), Vector2(WALL_THICKNESS, 280))  # left pillar
	_add_wall(Vector2(860, 460), Vector2(WALL_THICKNESS, 280))  # right pillar
	_add_wall(Vector2(640, 160), Vector2(300, WALL_THICKNESS))  # top bar
	_add_wall(Vector2(640, 580), Vector2(300, WALL_THICKNESS))  # bottom bar


## One wall: a StaticBody2D with a box shape and a ColorRect so we can see it.
func _add_wall(center: Vector2, size: Vector2) -> void:
	var wall := StaticBody2D.new()
	wall.position = center
	wall.collision_layer = 2  # layer 2 = walls (see CONTRACT.md)
	wall.collision_mask = 0

	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = size
	shape.shape = box
	wall.add_child(shape)

	var rect := ColorRect.new()
	rect.size = size
	rect.position = -size / 2  # ColorRect grows from its top-left, so center it
	rect.color = WALL_COLOR
	wall.add_child(rect)

	add_child(wall)


## Marker2Ds in group "creature_spawn". The creature finds them by group.
func _build_spawn_points() -> void:
	for i in SPAWN_POSITIONS.size():
		var marker := Marker2D.new()
		marker.name = "Spawn%d" % i
		marker.position = SPAWN_POSITIONS[i]
		marker.add_to_group("creature_spawn")
		add_child(marker)
