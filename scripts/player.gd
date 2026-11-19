extends CharacterBody2D
## The player. Top-down, 8-direction movement with WASD or the arrow keys.
## Freezes after the game ends. Jumps to the checkpoint when respawning,
## and to the landing spot when dropping through a trap door.
## On death it plays the die animation first, then jumps to the checkpoint.
## Every jump goes to the nearest free spot, so we never land inside a prop.

const BEAM_TURN := 0.2  # how fast the beam turns to the new direction (0..1 per frame)

var _dying := false            # die animation playing: no moving, teleport waits
var _pending_target := Vector2.ZERO  # where to jump next
var _has_pending := false       # a jump is waiting (false on game over: stay down)

@onready var _camera: Camera2D = $Camera2D
@onready var _sprite: AnimatedSprite2D = $Sprite
@onready var _body_shape: CollisionShape2D = $CollisionShape2D
@onready var _beam: PointLight2D = $Beam  # long oval of light ahead of us


func _ready() -> void:
	add_to_group("player")  # monster, rooms and doors find us by this group
	GameManager.player_died.connect(_on_player_died)
	GameManager.player_respawned.connect(_go_to)
	GameManager.player_dropped.connect(_on_player_dropped)
	_sprite.animation_finished.connect(_on_sprite_animation_finished)


func _on_player_dropped(target: Vector2, _risky: bool) -> void:
	_go_to(target)


func _physics_process(_delta: float) -> void:
	# Jumps happen here: physics queries are safe in _physics_process,
	# but not inside the trap door's body_entered callback.
	if _has_pending and not _dying:
		_has_pending = false
		_teleport_to(_find_free_spot(_pending_target))
	if _dying:
		velocity = Vector2.ZERO
		return  # lying still while the die animation plays
	if GameManager.is_over:
		velocity = Vector2.ZERO
		_sprite.play("idle")
		return
	# get_vector gives a direction of length <= 1, so diagonals aren't faster.
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * GameManager.PLAYER_SPEED
	move_and_slide()
	_update_animation(direction)


## Run when moving, idle when still. The sheet faces right, so flip for left.
func _update_animation(direction: Vector2) -> void:
	if direction == Vector2.ZERO:
		_sprite.play("idle")
	else:
		_sprite.play("run")
		# Turn the beam smoothly toward where we walk. When still it keeps the last direction.
		_beam.rotation = lerp_angle(_beam.rotation, direction.angle(), BEAM_TURN)
	if direction.x < 0.0:
		_sprite.flip_h = true
	elif direction.x > 0.0:
		_sprite.flip_h = false


## Caught: play the die animation where we stand.
## GameManager sends player_respawned right after this (or ends the game).
func _on_player_died(_deaths_here: int) -> void:
	_dying = true
	velocity = Vector2.ZERO
	_sprite.play("die")


## Remember the spot; _physics_process jumps there.
func _go_to(target: Vector2) -> void:
	_pending_target = target
	_has_pending = true  # _physics_process jumps (after the die animation if dying)


## Die animation done: jump to the checkpoint. On game over there is no
## checkpoint to go to, so we stay down.
func _on_sprite_animation_finished() -> void:
	if _sprite.animation != "die" or not _has_pending:
		return
	_dying = false  # _physics_process now does the jump
	_sprite.play("idle")


## Ring search: the target if it is free, else the nearest free point on
## rings around it (FREE_SPOT_STEP apart, 8 more points on each ring).
func _find_free_spot(target: Vector2) -> Vector2:
	if _is_free(target):
		return target
	for ring in range(1, GameManager.FREE_SPOT_RINGS + 1):
		var radius := ring * GameManager.FREE_SPOT_STEP
		var count := ring * 8  # bigger ring, more points
		for i in count:
			var spot := target + Vector2.RIGHT.rotated(TAU * i / count) * radius
			if _is_free(spot):
				return spot
	return target  # nothing free nearby: use the marker as it is


## True if our collision box at this spot touches no wall or prop (layer 2).
func _is_free(spot: Vector2) -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _body_shape.shape
	query.transform = Transform2D(0.0, spot)
	query.collision_mask = 2
	return get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


## Move instantly, and snap the camera so it doesn't slide across the map.
func _teleport_to(target: Vector2) -> void:
	global_position = target
	velocity = Vector2.ZERO
	_camera.reset_smoothing()
