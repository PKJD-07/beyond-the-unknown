class_name TrapDoor
extends Area2D
## A trap door in the floor. Three states:
##   READY     E while standing on it: drop to another room.
##             Q while near it: open it for a few seconds as a lure.
##   OPEN      the monster falls in if it walks on it; the player drops if they do.
##   COOLDOWN  does nothing until the timer ends, then READY again.
## GameManager secretly marks some doors as risky (see drop_player).

enum State { READY, OPEN, COOLDOWN }

# Placeholder colours. Art can swap these (or replace Look with a sprite).
const READY_COLOR := Color(0.36, 0.22, 0.12)     # dark brown
const OPEN_COLOR := Color.BLACK
const OPEN_EDGE_COLOR := Color(0.85, 0.1, 0.1)   # red edge = danger
const COOLDOWN_COLOR := Color(0.45, 0.45, 0.45)  # grey
const NEAR_DISTANCE := 48.0  # Q works and the hint shows within this many px

var state := State.READY

@onready var _edge: ColorRect = $Edge  # 32x32, behind Look, shows as a 2 px border
@onready var _look: ColorRect = $Look  # 28x28 inside
@onready var _timer: Timer = $Timer    # ends OPEN and COOLDOWN


func _ready() -> void:
	add_to_group("trap_door")  # GameManager and the HUD find doors by this group
	body_entered.connect(_on_body_entered)
	_timer.timeout.connect(_on_timer_timeout)
	_update_look()


func _unhandled_input(event: InputEvent) -> void:
	if GameManager.is_over or state != State.READY:
		return
	if event.is_action_pressed("interact") and player_on():
		get_viewport().set_input_as_handled()  # no other door reacts to this key
		_drop_player()
	elif event.is_action_pressed("lure") and player_near():
		get_viewport().set_input_as_handled()
		_open()


## True when the player is standing on this door.
func player_on() -> bool:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	return player != null and overlaps_body(player)


## True when the player is within NEAR_DISTANCE of the door's centre.
func player_near() -> bool:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	return player != null and global_position.distance_to(player.global_position) <= NEAR_DISTANCE


## What the HUD shows when the player is near this door.
func hint_text() -> String:
	if state == State.READY:
		return "E: drop  Q: lure"
	if state == State.COOLDOWN:
		return "Cooling down"
	return ""


func _drop_player() -> void:
	GameManager.drop_player(self)
	_start_cooldown()


## Q: open as a lure for a few seconds.
func _open() -> void:
	_set_state(State.OPEN)
	_timer.start(GameManager.LURE_OPEN_SECONDS)
	# If the monster is already standing here, body_entered won't fire: it falls now.
	for body in get_overlapping_bodies():
		if body.is_in_group("creature"):
			_monster_fell()
			return


func _monster_fell() -> void:
	GameManager.creature_fell()
	_start_cooldown()


func _start_cooldown() -> void:
	_set_state(State.COOLDOWN)
	_timer.start(GameManager.DOOR_COOLDOWN_SECONDS)


func _on_body_entered(body: Node2D) -> void:
	if state != State.OPEN or GameManager.is_over:
		return
	if body.is_in_group("creature"):
		_monster_fell()
	elif body.is_in_group("player"):
		_drop_player()  # walked onto an open door: drop like E


## OPEN ran out: cooldown. COOLDOWN ran out: ready again.
func _on_timer_timeout() -> void:
	if state == State.OPEN:
		_start_cooldown()
	else:
		_set_state(State.READY)


func _set_state(new_state: State) -> void:
	state = new_state
	_update_look()


func _update_look() -> void:
	if state == State.READY:
		_look.color = READY_COLOR
		_edge.color = READY_COLOR
	elif state == State.OPEN:
		_look.color = OPEN_COLOR
		_edge.color = OPEN_EDGE_COLOR
	else:
		_look.color = COOLDOWN_COLOR
		_edge.color = COOLDOWN_COLOR
