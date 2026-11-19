extends CharacterBody2D
## The creature. Chases the player and starts an encounter on touch.
## After each encounter it jumps to a far spawn point and rests for a moment.
## Needs: player in group "player", Marker2Ds in group "creature_spawn".

@export var base_speed := 70.0       # speed on night 1 (player walks at 250)
@export var speed_per_night := 15.0  # added each new night
@export var pause_seconds := 3.0     # rest time after an encounter

var _paused := false

@onready var _touch: Area2D = $Touch
@onready var _pause_timer: Timer = $PauseTimer


func _ready() -> void:
	_pause_timer.wait_time = pause_seconds
	_pause_timer.timeout.connect(_on_pause_timeout)
	_touch.body_entered.connect(_on_touch_body_entered)
	EncounterManager.encounter_finished.connect(_on_encounter_finished)


func _physics_process(_delta: float) -> void:
	# Stand still while paused, during an encounter, or after the game ends.
	if _paused or EncounterManager.in_encounter or EncounterManager.is_over:
		velocity = Vector2.ZERO
		return
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	# Walk straight at the player. move_and_slide slides us along walls.
	var direction := global_position.direction_to(player.global_position)
	velocity = direction * current_speed()
	move_and_slide()


## Gets faster every night.
func current_speed() -> float:
	return base_speed + (EncounterManager.night - 1) * speed_per_night


func _on_touch_body_entered(body: Node2D) -> void:
	if _paused:
		return
	if body.is_in_group("player"):
		EncounterManager.start_encounter()


func _on_encounter_finished(_entry: Dictionary) -> void:
	_teleport_away()
	_paused = true
	modulate.a = 0.4  # faded = resting, harmless
	_pause_timer.start()


func _on_pause_timeout() -> void:
	_paused = false
	modulate.a = 1.0
	# If the player is already touching us, body_entered won't fire again.
	for body in _touch.get_overlapping_bodies():
		_on_touch_body_entered(body)


## Jump to a random spawn point, but never the one nearest the player.
func _teleport_away() -> void:
	var spawns := get_tree().get_nodes_in_group("creature_spawn")
	if spawns.is_empty():
		return
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var choices: Array[Node] = spawns.duplicate()
	if player != null and spawns.size() > 1:
		choices.erase(_nearest_to(spawns, player.global_position))
	var target := choices.pick_random() as Node2D
	global_position = target.global_position


func _nearest_to(spawns: Array[Node], point: Vector2) -> Node2D:
	var nearest: Node2D = null
	var best_distance := INF
	for spawn in spawns:
		var marker := spawn as Node2D
		var distance := marker.global_position.distance_to(point)
		if distance < best_distance:
			best_distance = distance
			nearest = marker
	return nearest
