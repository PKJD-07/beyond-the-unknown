class_name TrapDoor
extends Area2D
## A trap door in the floor. Three states:
##   READY     E while standing on it: drop to another room.
##             Q while near it: open it for a few seconds as a lure.
##   OPEN      the monster falls in if it walks on it; the player drops if they do.
##   COOLDOWN  does nothing until the timer ends, then READY again.
## GameManager secretly marks some doors as risky (see drop_player).

enum State { READY, OPEN, COOLDOWN }

# One 64x64 picture per state. All three share the same frame, so they swap in place.
const READY_TEXTURE := preload("res://art/objects/trapdoor_ready.png")        # green light
const OPEN_TEXTURE := preload("res://art/objects/trapdoor_open.png")          # red light, pit
const COOLDOWN_TEXTURE := preload("res://art/objects/trapdoor_cooldown.png")  # orange light, lock
const NEAR_DISTANCE := 48.0  # Q works and the hint shows within this many px
# Glow colour per state, so doors are visible in the dark.
const READY_GLOW := Color(0.3, 1.0, 0.4)     # green
const OPEN_GLOW := Color(1.0, 0.2, 0.15)     # red
const COOLDOWN_GLOW := Color(1.0, 0.55, 0.1) # orange

var state := State.READY

@onready var _look: Sprite2D = $Look  # the door picture, centred on the Area2D
@onready var _glow: PointLight2D = $Glow  # small light on the floor around the door
@onready var _timer: Timer = $Timer   # ends OPEN and COOLDOWN


func _ready() -> void:
	add_to_group("trap_door")  # GameManager and the HUD find doors by this group
	body_entered.connect(_on_body_entered)
	_timer.timeout.connect(_on_timer_timeout)
	_update_look()


func _unhandled_input(event: InputEvent) -> void:
	if GameManager.is_over:
		return
	if state == State.COOLDOWN:
		_check_denied(event)
		return
	if state != State.READY:
		return
	if event.is_action_pressed("interact") and player_on():
		get_viewport().set_input_as_handled()  # no other door reacts to this key
		_drop_player()
	elif event.is_action_pressed("lure") and player_near():
		get_viewport().set_input_as_handled()
		_open()


## Sound only: E on this door or Q near it while it cools down plays "denied".
## Nothing else happens, and the key is not marked as handled.
func _check_denied(event: InputEvent) -> void:
	var tried_e := event.is_action_pressed("interact") and player_on()
	var tried_q := event.is_action_pressed("lure") and player_near()
	if tried_e or tried_q:
		AudioHooks.play_sfx("denied")


## True when the player is standing on this door.
func player_on() -> bool:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	return player != null and overlaps_body(player)


## True when the player is within NEAR_DISTANCE of the door's centre.
func player_near() -> bool:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	return player != null and global_position.distance_to(player.global_position) <= NEAR_DISTANCE


## What the HUD shows when the player is near this door ("" = nothing).
func hint_text() -> String:
	if state == State.READY:
		return "[E] Drop   [Q] Lure"
	if state == State.COOLDOWN:
		return "Cooling down... %d" % ceili(_timer.time_left)  # whole seconds left, 12 .. 1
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
		if body is Creature:
			_monster_fell(body as Creature)
			return  # one monster per lure: the door now cools down


func _monster_fell(creature: Creature) -> void:
	GameManager.creature_fell(creature)
	_start_cooldown()


func _start_cooldown() -> void:
	_set_state(State.COOLDOWN)
	_timer.start(GameManager.DOOR_COOLDOWN_SECONDS)


func _on_body_entered(body: Node2D) -> void:
	if state != State.OPEN or GameManager.is_over:
		return
	if body is Creature:
		_monster_fell(body as Creature)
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
		_look.texture = READY_TEXTURE
		_glow.color = READY_GLOW
	elif state == State.OPEN:
		_look.texture = OPEN_TEXTURE
		_glow.color = OPEN_GLOW
	else:
		_look.texture = COOLDOWN_TEXTURE
		_glow.color = COOLDOWN_GLOW
