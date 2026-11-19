extends CharacterBody2D
## Test player: a blue square moved with the arrow keys.

const SPEED := 250.0
const SIZE := Vector2(32, 32)


func _ready() -> void:
	add_to_group("player")  # creature and exit find the player by this group
	collision_layer = 1  # layer 1 = player
	collision_mask = 2   # bump into walls only

	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = SIZE
	shape.shape = box
	add_child(shape)

	var rect := ColorRect.new()
	rect.size = SIZE
	rect.position = -SIZE / 2
	rect.color = Color.CORNFLOWER_BLUE
	add_child(rect)


func _physics_process(_delta: float) -> void:
	# Freeze during an encounter or after the game ends (from CONTRACT.md).
	if EncounterManager.in_encounter or EncounterManager.is_over:
		velocity = Vector2.ZERO
		return
	# Built-in ui_* actions, so no input map changes are needed.
	var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	velocity = direction * SPEED
	move_and_slide()
