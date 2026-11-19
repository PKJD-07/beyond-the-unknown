extends Node
## Autoload "GameManager". Owns all game rules and state: checkpoints,
## lives, power cells and win/lose. It has no visuals.
## Scenes call its functions and listen to its signals (see docs/CONTRACT.md).

signal checkpoint_saved(room_name: String)
signal player_died(lives_left: int)
signal player_respawned(position: Vector2)
signal player_dropped(position: Vector2, risky: bool)
signal creature_lost_track(seconds: float)
signal creature_gone(seconds: float)
signal cells_changed(collected: int, needed: int)
signal exit_unlocked
signal game_over(won: bool, reason: String)

# ---- Balance numbers ----
const PLAYER_SPEED := 150.0
const CREATURE_BASE_SPEED := 70.0
const CREATURE_SPEED_PER_CELL := 15.0  # monster gets faster per cell collected
const CELLS_TO_EXIT := 3
const STARTING_LIVES := 3            # lives for the whole run
const RESPAWN_WAIT_SECONDS := 3.0    # monster waits after the player respawns
const LOST_TRACK_SECONDS := 4.0      # monster wanders after a normal drop
const LURE_OPEN_SECONDS := 5.0       # Q keeps a door open this long
const CREATURE_GONE_SECONDS := 6.0   # monster is gone after falling in
const CREATURE_RETURN_WAIT_SECONDS := 3.0  # then it waits this long before chasing
const CREATURE_ROAR_SECONDS := 0.4   # monster roars this long after a catch, then the kill
const FREE_SPOT_STEP := 16.0        # landing/respawn search: distance between rings
const FREE_SPOT_RINGS := 6          # ...and how many rings to try around the marker
const DOOR_COOLDOWN_SECONDS := 12.0  # after any use of a door
const RISKY_DOOR_RATIO := 4          # 1 in 4 doors is risky, at least 1
const TUTORIAL_DOOR_DISTANCE := 80.0  # trap door tutorial opens this close to a door (first run)
const CELL_HINT_SECONDS := 3.0       # "Power cell" hint stays this long (first run)

# ---- Debug ----
const DEMO_MODE := true  # debug keys (F8 darkness off). Set false before submitting.

# ---- Level ----
const CORRIDOR_ROOM_NAME := "Main Corridor"  # checkpoint here is in front of the doorway used

# ---- Scenes ----
const TITLE_SCENE := "res://scenes/title.tscn"
const MAIN_SCENE := "res://scenes/main.tscn"

# ---- State ----
var cells := 0
var is_over := false
var checkpoint := Vector2.ZERO
var current_room: Node = null      # room the player is in
var creature_room: Node = null     # room the monster is in
var lives := STARTING_LIVES        # lives left; 0 = game over
var risky_doors: Array[Node] = []  # trap doors that drop you into the monster's room
var total_deaths := 0              # all deaths this run (for the win screen)
var play_time := 0.0               # seconds played this run (stops on pause and at the end)

# ---- Session state: never reset by start_new_game() or start_run() ----
var run_count := 0                 # runs started this session (start_run adds 1)
var tutorial_seen := false         # trap door tutorial shown already
var cell_hint_seen := false        # power cell hint shown already
var tutorial_open := false         # tutorial panel on screen (the pause menu stays shut)


func _ready() -> void:
	start_new_game()


## Run clock. GameManager pauses with the tree, so pause-menu time is not counted.
func _process(delta: float) -> void:
	if not is_over:
		play_time += delta


## Reset everything. On restart call this, THEN reload the scene.
func start_new_game() -> void:
	cells = 0
	is_over = false
	checkpoint = Vector2.ZERO
	current_room = null
	creature_room = null
	lives = STARTING_LIVES
	total_deaths = 0
	play_time = 0.0
	tutorial_open = false  # a new scene has no panel open
	risky_doors.clear()  # new ones are picked by pick_risky_doors() once the scene loads
	cells_changed.emit(cells, CELLS_TO_EXIT)


## Start a fresh run: title Start, Restart, Play again, pause Restart and R.
func start_run() -> void:
	get_tree().paused = false  # we may come from the pause menu
	run_count += 1
	start_new_game()
	get_tree().change_scene_to_file(MAIN_SCENE)


## Back to the title screen (end screens and pause menu).
func go_to_title() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(TITLE_SCENE)


## True in the first run of the session (tutorial and cell hint only show then).
## 0 = main.tscn was started straight from the editor, which also counts as the first run.
func is_first_run() -> bool:
	return run_count <= 1


## main.gd calls this in _ready, when all trap doors exist.
## (start_new_game runs before the new scene is loaded, so it can't see the doors.)
## Picks 1 in RISKY_DOOR_RATIO doors at random, at least 1.
func pick_risky_doors() -> void:
	risky_doors.clear()
	var doors := get_tree().get_nodes_in_group("trap_door")
	if doors.is_empty():
		return
	doors.shuffle()
	var count := maxi(1, floori(doors.size() / float(RISKY_DOOR_RATIO)))
	for i in count:
		risky_doors.append(doors[i])


## room.gd calls this when the player walks into a room. Saves a checkpoint.
## Main Corridor: the checkpoint is in front of the doorway the player came through.
## Every doorway is in the middle of its room's wall, so its x is the old room's x.
func enter_room(room: Node) -> void:
	if room == current_room:
		return  # stepped out into a doorway and back in: nothing new
	var point: Vector2 = room.checkpoint_position()
	if room.name == CORRIDOR_ROOM_NAME and current_room != null:
		point = Vector2(current_room.global_position.x, room.global_position.y)
	_save_checkpoint(room, point)


## Set the player's room and respawn point.
func _save_checkpoint(room: Node, point: Vector2) -> void:
	current_room = room
	checkpoint = point
	checkpoint_saved.emit(room.name)


## room.gd calls this when the monster walks into a room.
func creature_entered_room(room: Node) -> void:
	creature_room = room


## creature.gd calls this when it touches the player.
func kill_player() -> void:
	if is_over:
		return
	lives -= 1
	total_deaths += 1
	player_died.emit(lives)
	if lives <= 0:
		_end(false, "It caught you %d times." % STARTING_LIVES)
		return
	player_respawned.emit(checkpoint)


func current_room_name() -> String:
	if current_room == null:
		return "nowhere"
	return current_room.name


## power_cell.gd calls this when the player touches a cell.
## Cells are never given back on death; only start_new_game resets them.
func collect_cell() -> void:
	if is_over:
		return
	cells += 1
	cells_changed.emit(cells, CELLS_TO_EXIT)
	if cells == CELLS_TO_EXIT:
		exit_unlocked.emit()


func can_exit() -> bool:
	return cells >= CELLS_TO_EXIT


## exit_door.gd calls this when the player walks into the exit.
func player_escaped() -> void:
	if can_exit() and not is_over:
		_end(true, "You escaped. You never found out what it was.")


## How much faster the monster is than its base speed.
func creature_speed_bonus() -> float:
	return cells * CREATURE_SPEED_PER_CELL


## Whole seconds played this run (HUD timer, end screens).
func play_time_seconds() -> int:
	return floori(play_time)


## Run time as "mm:ss", e.g. 75 seconds -> "01:15" (end screens).
func play_time_text() -> String:
	var seconds := play_time_seconds()
	var minutes := floori(seconds / 60.0)
	return "%02d:%02d" % [minutes, seconds % 60]


## trap_door.gd calls this when the player drops through a door (E, or walking onto an open one).
## Normal door: land in a random other room, and the monster loses track.
## Risky door: land in the monster's room, and it keeps chasing.
## If the monster is in the player's own room, a risky door acts like a normal one
## (a door never drops you back into the room you dropped from).
func drop_player(door: Node) -> void:
	if is_over:
		return
	var risky := risky_doors.has(door) and creature_room != null and creature_room != current_room
	var target: Node = creature_room if risky else _random_other_room()
	if target == null:
		return  # no rooms in the level
	# Not enter_room: a drop uses the room's own Checkpoint marker, even in the corridor.
	_save_checkpoint(target, target.checkpoint_position())
	player_dropped.emit(target.landing_position(), risky)
	if not risky:
		creature_lost_track.emit(LOST_TRACK_SECONDS)


## trap_door.gd calls this when the monster walks onto an open (lured) door.
func creature_fell() -> void:
	if is_over:
		return
	creature_gone.emit(CREATURE_GONE_SECONDS)


## Any room except the one the player is in now.
func _random_other_room() -> Node:
	var choices: Array[Node] = []
	for room in get_tree().get_nodes_in_group("room"):
		if room != current_room:
			choices.append(room)
	if choices.is_empty():
		return current_room
	return choices.pick_random()


func _end(won: bool, reason: String) -> void:
	is_over = true  # this also stops the clock (_process)
	game_over.emit(won, reason)
