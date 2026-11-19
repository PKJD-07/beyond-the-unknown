extends CharacterBody2D
## The player. Top-down, 8-direction movement with WASD or the arrow keys.
## Freezes after the game ends. Jumps to the checkpoint when respawning,
## and to the landing spot when dropping through a trap door.

@onready var _camera: Camera2D = $Camera2D


func _ready() -> void:
	add_to_group("player")  # monster, rooms and doors find us by this group
	GameManager.player_respawned.connect(_teleport_to)
	GameManager.player_dropped.connect(_on_player_dropped)


func _on_player_dropped(target: Vector2, _risky: bool) -> void:
	_teleport_to(target)


func _physics_process(_delta: float) -> void:
	if GameManager.is_over:
		velocity = Vector2.ZERO
		return
	# get_vector gives a direction of length <= 1, so diagonals aren't faster.
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * GameManager.PLAYER_SPEED
	move_and_slide()


## Move instantly, and snap the camera so it doesn't slide across the map.
func _teleport_to(target: Vector2) -> void:
	global_position = target
	velocity = Vector2.ZERO
	_camera.reset_smoothing()
