extends Node
## Autoload "GameManager". Owns all game rules and state: checkpoints,
## deaths per room, power cells and win/lose. It has no visuals.
## Scenes call its functions and listen to its signals (see docs/CONTRACT.md).

signal checkpoint_saved(room_name: String)
signal player_died(deaths_here: int)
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
const SPEED_PER_CELL := 15.0         # monster gets faster per cell (Phase D)
const CELLS_TO_EXIT := 3
const DEATHS_TO_LOSE := 3            # deaths in the SAME room
const RESPAWN_WAIT_SECONDS := 3.0    # monster waits after the player respawns
const LOST_TRACK_SECONDS := 4.0      # Phase C
const LURE_OPEN_SECONDS := 5.0       # Phase C
const CREATURE_GONE_SECONDS := 6.0   # Phase C
const DOOR_COOLDOWN_SECONDS := 12.0  # Phase C
const RISKY_DOOR_RATIO := 4          # 1 in 4 doors is risky, at least 1 (Phase C)

# ---- State ----
var cells := 0
var is_over := false
var checkpoint := Vector2.ZERO
var current_room: Node = null      # room the player is in
var creature_room: Node = null     # room the monster is in
var deaths_by_room := {}           # room name (String) -> deaths (int)


func _ready() -> void:
	start_new_game()


## Reset everything. On restart call this, THEN reload the scene.
func start_new_game() -> void:
	cells = 0
	is_over = false
	checkpoint = Vector2.ZERO
	current_room = null
	creature_room = null
	deaths_by_room.clear()
	cells_changed.emit(cells, CELLS_TO_EXIT)


## room.gd calls this when the player walks into a room. Saves a checkpoint.
func enter_room(room: Node) -> void:
	if room == current_room:
		return  # stepped out into a doorway and back in: nothing new
	current_room = room
	checkpoint = room.checkpoint_position()
	checkpoint_saved.emit(room.name)


## room.gd calls this when the monster walks into a room.
func creature_entered_room(room: Node) -> void:
	creature_room = room


## creature.gd calls this when it touches the player.
func kill_player() -> void:
	if is_over:
		return
	var room_name := current_room_name()
	var deaths: int = deaths_by_room.get(room_name, 0) + 1
	deaths_by_room[room_name] = deaths
	player_died.emit(deaths)
	if deaths >= DEATHS_TO_LOSE:
		_end(false, "It caught you %d times in %s." % [deaths, room_name])
		return
	player_respawned.emit(checkpoint)


## Deaths in the room the player is in now (for the HUD).
func deaths_here() -> int:
	return deaths_by_room.get(current_room_name(), 0)


func current_room_name() -> String:
	if current_room == null:
		return "nowhere"
	return current_room.name


## power_cell.gd calls this (Phase D).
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


## How much faster the monster is than its base speed (wired in Phase D).
func creature_speed_bonus() -> float:
	return cells * SPEED_PER_CELL


## trap_door.gd calls this on E. Stub until Phase C.
func drop_player(_door: Node) -> void:
	pass


## trap_door.gd calls this when the monster falls into a lured door. Stub until Phase C.
func creature_fell() -> void:
	pass


func _end(won: bool, reason: String) -> void:
	is_over = true
	game_over.emit(won, reason)
