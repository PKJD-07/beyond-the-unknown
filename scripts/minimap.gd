class_name Minimap
extends Control
## Small schematic map in the top-left corner of the HUD. Not a render of the level:
## every room is a filled rectangle, doorways are floor-coloured gaps in the dark walls.
## Room rectangles are read once at start from the room nodes.
## Every frame it only calls queue_redraw(); _draw() paints about 40 simple shapes.
## Monsters are never shown (horror game), except a short red flash where one falls into a lure.

const THEME := preload("res://scenes/ui_theme.tres")  # same dark panel with thin red border
const MAP_WIDTH := 220.0   # map drawing width in px; height follows the level shape
const PADDING := 8.0       # space between the panel border and the map
const ROOM_MARGIN := 16.0  # room areas are 16 px smaller than the floor on each side
const DOOR_LEFT := -40.0   # doorway starts this far from the room centre (world px)...
const DOOR_WIDTH := 78.0   # ...and is this wide (x 216-294 of every room image)

const UNVISITED_COLOR := Color(0.1, 0.1, 0.14)    # fog of war: not been there yet
const VISITED_COLOR := Color(0.3, 0.32, 0.38)     # been there
const CURRENT_OUTLINE := Color(0.9, 0.9, 0.95)    # thin outline around the room you are in
const PLAYER_COLOR := Color.WHITE
const CELL_COLOR := Color(1.0, 0.85, 0.2)         # yellow
const EXIT_LOCKED := Color(1.0, 0.2, 0.15)        # red
const EXIT_UNLOCKED := Color(0.2, 1.0, 0.35)      # green
const DOOR_READY := Color(0.55, 0.55, 0.6)        # grey
const DOOR_COOLDOWN := Color(1.0, 0.55, 0.1)      # orange
const FALL_COLOR := Color(1.0, 0.1, 0.1)          # monster fell into a lure
const FALL_FLASH_SECONDS := 1.0
const DOT_RADIUS := 2.5    # player and cell dots, in px
const DOOR_SIZE := 3.0     # trap door squares, in px
const EXIT_SIZE := Vector2(6, 4)

var _scale := 1.0                  # world px -> map px
var _world_origin := Vector2.ZERO  # top-left corner of the level, in world px
var _rooms: Array[Node] = []          # room nodes, same order as the two arrays below
var _room_rects: Array[Rect2] = []    # each room's floor on the map
var _doorway_rects: Array[Rect2] = [] # each room's doorway on the map (empty for the corridor)
var _visited: Array[Node] = []        # rooms the player has been in
var _exit: Node2D
var _fall_position := Vector2.ZERO    # where the last monster fell (world px)
var _fall_time_left := 0.0            # > 0 while the red flash shows


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_exit = get_tree().get_first_node_in_group("exit_door") as Node2D
	_read_rooms()
	GameManager.creature_gone.connect(_on_creature_gone)


## Read every room's floor once, find the level size, then work out the doorways.
func _read_rooms() -> void:
	var world_rects: Array[Rect2] = []
	var bounds := Rect2()
	for node in get_tree().get_nodes_in_group("room"):
		var room := node as Node2D
		var box := room.get_node("CollisionShape2D").shape as RectangleShape2D
		var floor_size := box.size + Vector2.ONE * ROOM_MARGIN * 2  # area + 16 px each side = floor
		var rect := Rect2(room.global_position - floor_size / 2, floor_size)
		if world_rects.is_empty():
			bounds = rect
		else:
			bounds = bounds.merge(rect)  # grow to fit every room
		_rooms.append(room)
		world_rects.append(rect)

	_world_origin = bounds.position
	_scale = MAP_WIDTH / bounds.size.x
	size = bounds.size * _scale + Vector2.ONE * PADDING * 2

	var corridor := _corridor_rect(world_rects)
	for rect in world_rects:
		_room_rects.append(Rect2(_to_map(rect.position), rect.size * _scale))
		_doorway_rects.append(_doorway_rect(rect, corridor))


## The Main Corridor's floor (world px).
func _corridor_rect(world_rects: Array[Rect2]) -> Rect2:
	for i in _rooms.size():
		if _rooms[i].name == GameManager.CORRIDOR_ROOM_NAME:
			return world_rects[i]
	return Rect2()


## A room's doorway on the map: a strip across the wall between the room and the corridor.
## Rooms above the corridor have their door at the bottom, rooms below at the top.
func _doorway_rect(room: Rect2, corridor: Rect2) -> Rect2:
	if room == corridor:
		return Rect2()  # the corridor itself has no doorway
	var left := room.get_center().x + DOOR_LEFT
	var top: float
	var bottom: float
	if room.position.y < corridor.position.y:
		top = room.end.y              # room above: from its bottom edge...
		bottom = corridor.position.y  # ...down to the corridor
	else:
		top = corridor.end.y          # room below: from the corridor...
		bottom = room.position.y      # ...down to its top edge
	var world := Rect2(left, top, DOOR_WIDTH, bottom - top)
	return Rect2(_to_map(world.position), world.size * _scale)


## World position -> position on this Control.
func _to_map(world: Vector2) -> Vector2:
	return (world - _world_origin) * _scale + Vector2.ONE * PADDING


func _process(delta: float) -> void:
	var room := GameManager.current_room
	if room != null and not _visited.has(room):
		_visited.append(room)
	_fall_time_left = maxf(_fall_time_left - delta, 0.0)
	queue_redraw()  # _draw runs once at the end of this frame


func _draw() -> void:
	draw_style_box(THEME.get_stylebox("panel", "PanelContainer"), Rect2(Vector2.ZERO, size))
	_draw_rooms()
	_draw_markers()


## Rooms and their doorways: dark if never visited, lighter if visited, outline on the current one.
func _draw_rooms() -> void:
	for i in _rooms.size():
		var color := VISITED_COLOR if _visited.has(_rooms[i]) else UNVISITED_COLOR
		draw_rect(_room_rects[i], color)
		if _doorway_rects[i].has_area():
			draw_rect(_doorway_rects[i], color)
	var current := _rooms.find(GameManager.current_room)
	if current != -1:
		draw_rect(_room_rects[current], CURRENT_OUTLINE, false, 1.0)  # false = outline only


func _draw_markers() -> void:
	# Trap doors: grey, orange while cooling down.
	for node in get_tree().get_nodes_in_group("trap_door"):
		var door := node as TrapDoor
		var color := DOOR_COOLDOWN if door.state == TrapDoor.State.COOLDOWN else DOOR_READY
		var corner := _to_map(door.global_position) - Vector2.ONE * DOOR_SIZE / 2
		draw_rect(Rect2(corner, Vector2.ONE * DOOR_SIZE), color)

	# Exit: red while locked, green once all cells are in.
	if _exit != null:
		var exit_color := EXIT_UNLOCKED if GameManager.can_exit() else EXIT_LOCKED
		draw_rect(Rect2(_to_map(_exit.global_position) - EXIT_SIZE / 2, EXIT_SIZE), exit_color)

	# Power cells not picked up yet.
	for node in get_tree().get_nodes_in_group("power_cell"):
		var cell := node as PowerCell
		if not cell.is_taken():
			draw_circle(_to_map(cell.global_position), DOT_RADIUS, CELL_COLOR)

	# Monster fell into a lure: red dot that fades out over 1 s.
	if _fall_time_left > 0.0:
		var fall_color := FALL_COLOR
		fall_color.a = _fall_time_left / FALL_FLASH_SECONDS
		draw_circle(_to_map(_fall_position), DOT_RADIUS + 1.0, fall_color)

	# Player last, so it is always on top.
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player != null:
		draw_circle(_to_map(player.global_position), DOT_RADIUS, PLAYER_COLOR)


func _on_creature_gone(creature: Creature, _seconds: float) -> void:
	_fall_position = creature.global_position  # it is standing on the door right now
	_fall_time_left = FALL_FLASH_SECONDS
