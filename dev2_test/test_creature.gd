extends Area2D
## Test creature: a red square. Touching it starts an encounter.
## After each encounter it jumps to another spawn point and ignores the
## player for a few seconds, so encounters don't chain instantly.

const SIZE := Vector2(32, 32)
const IGNORE_SECONDS := 3.0

var spawn_points: Array[Marker2D] = []  # set by test_world.gd before add_child
var _current_spawn := 0
var _ignoring_player := false
var _ignore_timer: Timer


func _ready() -> void:
	collision_layer = 4  # layer 3 = creature (bit value 4)
	collision_mask = 1   # only notice the player

	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = SIZE
	shape.shape = box
	add_child(shape)

	var rect := ColorRect.new()
	rect.size = SIZE
	rect.position = -SIZE / 2
	rect.color = Color.CRIMSON
	add_child(rect)

	# A Timer child is freed with the scene, so restarting with R is safe.
	_ignore_timer = Timer.new()
	_ignore_timer.one_shot = true
	_ignore_timer.wait_time = IGNORE_SECONDS
	_ignore_timer.timeout.connect(_on_ignore_timeout)
	add_child(_ignore_timer)

	position = spawn_points[_current_spawn].position
	body_entered.connect(_on_body_entered)
	EncounterManager.encounter_finished.connect(_on_encounter_finished)


func _on_body_entered(body: Node2D) -> void:
	if _ignoring_player:
		return
	if body is CharacterBody2D:
		EncounterManager.start_encounter()


func _on_encounter_finished(_entry: Dictionary) -> void:
	_move_to_other_spawn()
	_ignoring_player = true
	modulate.a = 0.4  # faded = harmless for now
	_ignore_timer.start()


func _on_ignore_timeout() -> void:
	_ignoring_player = false
	modulate.a = 1.0
	# If the player is already standing on us, body_entered won't fire again.
	for body in get_overlapping_bodies():
		_on_body_entered(body)


## Pick any spawn point except the one we are on.
func _move_to_other_spawn() -> void:
	var choices: Array[int] = []
	for i in spawn_points.size():
		if i != _current_spawn:
			choices.append(i)
	_current_spawn = choices.pick_random()
	position = spawn_points[_current_spawn].position
