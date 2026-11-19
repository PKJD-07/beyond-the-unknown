class_name Creature
extends CharacterBody2D
## A monster (there can be more than one). Chases the player and kills on touch.
## States:
##   CHASE  follow the player
##   REST   stand still, faded and harmless (after the player respawns,
##          or after coming back from a fall)
##   LOST   lost track (player dropped through a door): walk to a random spawn
##   GONE   fell into a trap door: hidden, no collisions
##   CATCH  touched the player: stands still and roars, then kills
## Needs: player in group "player", Marker2Ds in group "creature_spawn".
## Two monsters push apart when close (separation), so they don't walk as one.
## Uses the level's NavigationRegion2D to path around walls. With no
## navigation in the level, it falls back to walking straight at its goal.

enum State { CHASE, REST, LOST, GONE, CATCH }

const ARRIVE_DISTANCE := 8.0  # LOST: close enough to the spawn, stop walking
const EMERGE_SECONDS := 0.4   # how long the emerge frame shows
# Visuals only (no effect on gameplay):
const BOB_PIXELS := 4.0       # chasing: the body floats up this far and back
const BOB_HZ := 1.5           # bobs per second
const PULSE := 0.04           # chasing: the body grows up to 4 % at the top of the bob
const ROAR_DISTANCE := 90.0   # player this close: show the roar frame
const DASH_CELLS := 2         # from this many cells (faster monster): show "move"
const REST_ANIM_SPEED := 0.75 # idle runs at 4 fps; resting plays it at 3 fps

var room: Node = null               # room this monster is in (room.gd sets it)
var speed_factor := 1.0             # main.gd sets SECOND_CREATURE_SPEED_FACTOR on the second one
var _state := State.CHASE
var _bob_time := 0.0                # seconds of bobbing so far
var _sprite_y := 0.0                # sprite's y in the scene (base of the body)
var _sprite_scale := Vector2.ONE    # sprite's scale in the scene

@onready var _sprite: AnimatedSprite2D = $Sprite
@onready var _hold_timer: Timer = $HoldTimer  # roar / emerge frame time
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
	_hold_timer.timeout.connect(_on_hold_timer_timeout)
	_sprite.animation_finished.connect(_on_sprite_animation_finished)
	_sprite_y = _sprite.position.y
	_sprite_scale = _sprite.scale
	GameManager.player_respawned.connect(_on_player_respawned)
	GameManager.creature_lost_track.connect(_on_lost_track)
	GameManager.creature_gone.connect(_on_gone)


## Visuals only: pick the animation, face the player, bob while hunting.
func _process(delta: float) -> void:
	if _state == State.GONE:
		return  # the fall animation is playing
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player != null:
		_face(player)
	_bob(delta)
	if _state == State.CATCH or not _hold_timer.is_stopped():
		return  # catch roar or emerge frame is showing
	_sprite.speed_scale = 1.0
	if _state == State.REST:
		_sprite.speed_scale = REST_ANIM_SPEED
		_sprite.play("idle")
	elif player != null and global_position.distance_to(player.global_position) < ROAR_DISTANCE:
		_sprite.play("roar")  # about to catch: the scary frame
	elif GameManager.cells >= DASH_CELLS:
		_sprite.play("move")  # fast monster: dash look
	else:
		_sprite.play("idle")  # CHASE and LOST: floating blob


## Turn toward the player. Most frames face left; the roar frame faces right.
func _face(player: Node2D) -> void:
	var player_is_right := player.global_position.x > global_position.x
	if _sprite.animation == "roar":
		_sprite.flip_h = not player_is_right
	else:
		_sprite.flip_h = player_is_right


## CHASE / LOST: float up and down with a small pulse. The sprite grows from
## its base, so the feet and the shadow stay on the floor. Otherwise stand still.
func _bob(delta: float) -> void:
	if _state == State.CHASE or _state == State.LOST:
		_bob_time += delta
		var wave := 0.5 + 0.5 * sin(_bob_time * TAU * BOB_HZ)  # 0 to 1
		_sprite.position.y = _sprite_y - wave * BOB_PIXELS
		_sprite.scale = _sprite_scale * (1.0 + wave * PULSE)
	else:
		_sprite.position.y = _sprite_y
		_sprite.scale = _sprite_scale


func _physics_process(_delta: float) -> void:
	# Stand still while resting, gone, roaring, or after the game ends.
	if GameManager.is_over or _state == State.REST or _state == State.GONE or _state == State.CATCH:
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
	# Mix in a push away from other monsters, so they spread out.
	direction = (direction + _separation() * GameManager.CREATURE_SEPARATION_PUSH).normalized()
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


## Sum of directions away from every other monster that is too close (zero if none).
## Monsters that fell in don't count.
func _separation() -> Vector2:
	var push := Vector2.ZERO
	for node in get_tree().get_nodes_in_group("creature"):
		var other := node as Creature
		if other == self or not other.is_active():
			continue
		var gap := global_position.distance_to(other.global_position)
		if gap > 0.0 and gap < GameManager.CREATURE_SEPARATION_DISTANCE:
			push += other.global_position.direction_to(global_position)
	return push


## Base speed, plus CREATURE_SPEED_PER_CELL for every power cell collected,
## times speed_factor (the second monster is a bit slower).
func current_speed() -> float:
	return (GameManager.CREATURE_BASE_SPEED + GameManager.creature_speed_bonus()) * speed_factor


## False while fallen into a trap door (GONE). The risky door, heartbeat and
## separation ignore monsters that are not active.
func is_active() -> bool:
	return _state != State.GONE


## main.gd calls this right after spawning the second monster:
## show the emerge frame (plays monster_return), then wait before chasing.
func wake(seconds: float) -> void:
	_rest(seconds)
	_emerge()


func _on_touch_body_entered(body: Node2D) -> void:
	if GameManager.is_over:
		return
	if _state != State.CHASE and _state != State.LOST:
		return  # only a chasing or lost monster can catch
	if body.is_in_group("player"):
		_catch()


## Caught the player: stop and roar, the kill comes when HoldTimer ends.
func _catch() -> void:
	_state = State.CATCH
	velocity = Vector2.ZERO
	_sprite.play("roar")
	_hold_timer.start(GameManager.CREATURE_ROAR_SECONDS)


## Roar over: kill the player. Emerge over: nothing to do, _process
## switches back to idle / move by itself.
## If the player escaped during the roar (dropped through a door, or we
## fell in), the state is no longer CATCH and there is no kill.
func _on_hold_timer_timeout() -> void:
	if _state == State.CATCH:
		GameManager.kill_player()


## Show the emerge frame for a moment (after resting or falling).
func _emerge() -> void:
	_sprite.play("emerge")
	_hold_timer.start(EMERGE_SECONDS)
	AudioHooks.creature_returned(self)  # return sound, our growl back on


## The player went back to a checkpoint: jump away and rest for a moment.
## Every monster gets this signal, so all of them jump away.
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


## A monster fell into a lured trap door. If it was us: vanish for a while.
func _on_gone(creature: Creature, seconds: float) -> void:
	if creature != self:
		return  # another monster fell, we keep going
	_state = State.GONE
	_set_hidden(true)
	visible = true  # stay visible until the fall animation ends
	_hold_timer.stop()  # cancels a roar: no kill
	_sprite.speed_scale = 1.0  # fall always at 8 fps
	_sprite.play("fall")
	_state_timer.start(seconds)


## The fall animation ended: now hide the sprite.
func _on_sprite_animation_finished() -> void:
	if _state == State.GONE and _sprite.animation == "fall":
		visible = false


## REST and LOST end: chase again. GONE ends: come back away from the player, then rest.
func _on_state_timer_timeout() -> void:
	if _state == State.GONE:
		_set_hidden(false)
		global_position = _random_spawn_outside_player_room()
		_rest(GameManager.CREATURE_RETURN_WAIT_SECONDS)
		_emerge()
	elif _state == State.REST:
		_start_chase()
		_emerge()
	else:
		_start_chase()  # LOST ends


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


## A random spawn point that is NOT in the player's room and not next to
## another monster (so two monsters don't land on the same spot).
func _random_spawn_outside_player_room() -> Vector2:
	var spawns := get_tree().get_nodes_in_group("creature_spawn")
	if spawns.is_empty():
		return global_position  # no spawns: stay where we are
	var player_room := GameManager.current_room
	var outside: Array[Node] = []  # not in the player's room
	var best: Array[Node] = []     # not in the player's room and away from other monsters
	for spawn in spawns:
		var marker := spawn as Node2D
		if player_room == null or not player_room.contains_point(marker.global_position):
			outside.append(marker)
			if not _other_creature_near(marker.global_position):
				best.append(marker)
	var choices := best
	if choices.is_empty():
		choices = outside  # every spot outside is taken: share one
	if choices.is_empty():
		choices = spawns  # every spawn is in this room: any will do
	var target := choices.pick_random() as Node2D
	return target.global_position


## True if another monster is within CREATURE_SPAWN_APART of this point.
func _other_creature_near(point: Vector2) -> bool:
	for node in get_tree().get_nodes_in_group("creature"):
		var other := node as Node2D
		if other != self and other.global_position.distance_to(point) < GameManager.CREATURE_SPAWN_APART:
			return true
	return false
