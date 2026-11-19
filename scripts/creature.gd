extends CharacterBody2D
## The monster. Chases the player and kills on touch.
## States:
##   CHASE  follow the player
##   REST   stand still, faded and harmless (after the player respawns,
##          or after coming back from a fall)
##   LOST   lost track (player dropped through a door): walk to a random spawn
##   GONE   fell into a trap door: hidden, no collisions
## Needs: player in group "player", Marker2Ds in group "creature_spawn".
## Uses the level's NavigationRegion2D to path around walls. With no
## navigation in the level, it falls back to walking straight at its goal.

enum State { CHASE, REST, LOST, GONE }

const ARRIVE_DISTANCE := 8.0  # LOST: close enough to the spawn, stop walking

var _state := State.CHASE

@onready var _body_shape: CollisionShape2D = $CollisionShape2D
@onready var _touch: Area2D = $Touch
@onready var _state_timer: Timer = $PauseTimer  # ends REST, LOST and GONE
@onready var _agent: NavigationAgent2D = $NavAgent
@onready var _repath_timer: Timer = $RepathTimer  # every 0.2 s


func _ready() -> void:
	add_to_group("creature")  # rooms and trap doors find us by this group
	_state_timer.timeout.connect(_on_state_timer_timeout)
	_repath_timer.timeout.connect(_update_target)
	_touch.body_entered.connect(_on_touch_body_entered)
	GameManager.player_respawned.connect(_on_player_respawned)
	GameManager.creature_lost_track.connect(_on_lost_track)
	GameManager.creature_gone.connect(_on_gone)


func _physics_process(_delta: float) -> void:
	# Stand still while resting, gone, or after the game ends.
	if GameManager.is_over or _state == State.REST or _state == State.GONE:
		velocity = Vector2.ZERO
		return
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	# Goal: the player when chasing, the chosen spawn when lost.
	var goal := _agent.target_position
	if _state == State.CHASE:
		goal = player.global_position
	elif global_position.distance_to(goal) < ARRIVE_DISTANCE:
		velocity = Vector2.ZERO  # lost and already at the spawn: wait there
		return
	# Follow the nav path. Walk straight at the goal if there is no
	# navigation, or if we're at the end of the path (right next to it).
	var next_point := goal
	if _has_navigation() and not _agent.is_navigation_finished():
		next_point = _agent.get_next_path_position()
	var direction := global_position.direction_to(next_point)
	velocity = direction * current_speed()
	move_and_slide()  # slides along walls if we still bump one


## Called by RepathTimer: aim the nav agent at where the player is now.
## While LOST the agent keeps aiming at the spawn instead.
func _update_target() -> void:
	if _state == State.LOST:
		return
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player != null:
		_agent.target_position = player.global_position


## True when the level has a NavigationRegion2D (main.tscn does).
func _has_navigation() -> bool:
	return not NavigationServer2D.map_get_regions(_agent.get_navigation_map()).is_empty()


## Base speed, plus CREATURE_SPEED_PER_CELL for every power cell collected.
func current_speed() -> float:
	return GameManager.CREATURE_BASE_SPEED + GameManager.creature_speed_bonus()


func _on_touch_body_entered(body: Node2D) -> void:
	if GameManager.is_over or _state == State.REST or _state == State.GONE:
		return
	if body.is_in_group("player"):
		GameManager.kill_player()


## The player went back to a checkpoint: jump away and rest for a moment.
func _on_player_respawned(_position: Vector2) -> void:
	_set_hidden(false)
	global_position = _random_spawn_outside_player_room()
	_rest(GameManager.RESPAWN_WAIT_SECONDS)


## The player dropped through a normal trap door: wander to a spawn for a while.
func _on_lost_track(seconds: float) -> void:
	if _state == State.GONE:
		return  # already gone, nothing to lose track of
	_state = State.LOST
	modulate.a = 1.0
	_agent.target_position = _random_spawn_outside_player_room()
	_state_timer.start(seconds)


## Fell into a lured trap door: vanish for a while.
func _on_gone(seconds: float) -> void:
	_state = State.GONE
	_set_hidden(true)
	_state_timer.start(seconds)


## REST and LOST end: chase again. GONE ends: come back away from the player, then rest.
func _on_state_timer_timeout() -> void:
	if _state == State.GONE:
		_set_hidden(false)
		global_position = _random_spawn_outside_player_room()
		_rest(GameManager.CREATURE_RETURN_WAIT_SECONDS)
	else:
		_start_chase()


func _rest(seconds: float) -> void:
	_state = State.REST
	modulate.a = 0.4  # faded = resting, harmless
	_update_target()  # old path started at the old spot, so make a new one
	_state_timer.start(seconds)


func _start_chase() -> void:
	_state = State.CHASE
	modulate.a = 1.0
	_update_target()
	# If the player is already touching us, body_entered won't fire again.
	for body in _touch.get_overlapping_bodies():
		_on_touch_body_entered(body)


## Hide = invisible and no collisions, so nothing can touch or trigger us.
## set_deferred: physics settings can't change during a physics callback
## (trap doors call us from body_entered).
func _set_hidden(is_hidden: bool) -> void:
	visible = not is_hidden
	_body_shape.set_deferred("disabled", is_hidden)
	_touch.set_deferred("monitoring", not is_hidden)


## A random spawn point that is NOT in the player's room.
func _random_spawn_outside_player_room() -> Vector2:
	var spawns := get_tree().get_nodes_in_group("creature_spawn")
	if spawns.is_empty():
		return global_position  # no spawns: stay where we are
	var room := GameManager.current_room
	var choices: Array[Node] = []
	for spawn in spawns:
		var marker := spawn as Node2D
		if room == null or not room.contains_point(marker.global_position):
			choices.append(marker)
	if choices.is_empty():
		choices = spawns  # every spawn is in this room: any will do
	var target := choices.pick_random() as Node2D
	return target.global_position
