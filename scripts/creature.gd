extends CharacterBody2D
## The monster. Chases the player and kills on touch.
## After the player respawns it jumps to a spawn outside the player's room
## and waits a moment before chasing again.
## Needs: player in group "player", Marker2Ds in group "creature_spawn".
## Uses the level's NavigationRegion2D to path around walls. With no
## navigation in the level, it falls back to walking straight at the player.

var _paused := false

@onready var _touch: Area2D = $Touch
@onready var _pause_timer: Timer = $PauseTimer
@onready var _agent: NavigationAgent2D = $NavAgent
@onready var _repath_timer: Timer = $RepathTimer  # every 0.2 s


func _ready() -> void:
	add_to_group("creature")  # rooms find us by this group
	_pause_timer.timeout.connect(_on_pause_timeout)
	_repath_timer.timeout.connect(_update_target)
	_touch.body_entered.connect(_on_touch_body_entered)
	GameManager.player_respawned.connect(_on_player_respawned)


func _physics_process(_delta: float) -> void:
	# Stand still while paused or after the game ends.
	if _paused or GameManager.is_over:
		velocity = Vector2.ZERO
		return
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	# Follow the nav path. Walk straight at the player if there is no
	# navigation, or if we're at the end of the path (right next to them).
	var next_point := player.global_position
	if _has_navigation() and not _agent.is_navigation_finished():
		next_point = _agent.get_next_path_position()
	var direction := global_position.direction_to(next_point)
	velocity = direction * current_speed()
	move_and_slide()  # slides along walls if we still bump one


## Called by RepathTimer: aim the nav agent at where the player is now.
func _update_target() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player != null:
		_agent.target_position = player.global_position


## True when the level has a NavigationRegion2D (main.tscn does).
func _has_navigation() -> bool:
	return not NavigationServer2D.map_get_regions(_agent.get_navigation_map()).is_empty()


## Speed bonus per power cell is added in Phase D.
func current_speed() -> float:
	return GameManager.CREATURE_BASE_SPEED


func _on_touch_body_entered(body: Node2D) -> void:
	if _paused or GameManager.is_over:
		return
	if body.is_in_group("player"):
		GameManager.kill_player()


## The player went back to a checkpoint: jump away and rest for a moment.
func _on_player_respawned(_position: Vector2) -> void:
	_teleport_away()
	_paused = true
	modulate.a = 0.4  # faded = resting, harmless
	_pause_timer.start(GameManager.RESPAWN_WAIT_SECONDS)


func _on_pause_timeout() -> void:
	_paused = false
	modulate.a = 1.0
	# If the player is already touching us, body_entered won't fire again.
	for body in _touch.get_overlapping_bodies():
		_on_touch_body_entered(body)


## Jump to a random spawn point that is NOT in the player's room.
func _teleport_away() -> void:
	var spawns := get_tree().get_nodes_in_group("creature_spawn")
	if spawns.is_empty():
		return
	var room := GameManager.current_room
	var choices: Array[Node] = []
	for spawn in spawns:
		var marker := spawn as Node2D
		if room == null or not room.contains_point(marker.global_position):
			choices.append(marker)
	if choices.is_empty():
		choices = spawns  # every spawn is in this room: any will do
	var target := choices.pick_random() as Node2D
	global_position = target.global_position
	_update_target()  # old path started at the old spot, so make a new one
