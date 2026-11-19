extends Area2D
## Test exit: grey while locked, green once escape_unlocked fires.
## Walking into it asks the manager to end the game (it checks the fragments).

const SIZE := Vector2(48, 96)

var _rect: ColorRect


func _ready() -> void:
	collision_layer = 8  # layer 4 = pickups/doors (bit value 8)
	collision_mask = 1   # only notice the player

	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = SIZE
	shape.shape = box
	add_child(shape)

	_rect = ColorRect.new()
	_rect.size = SIZE
	_rect.position = -SIZE / 2
	_rect.color = Color.DIM_GRAY
	add_child(_rect)

	body_entered.connect(_on_body_entered)
	EncounterManager.escape_unlocked.connect(_on_escape_unlocked)
	if EncounterManager.can_escape():
		_on_escape_unlocked()


func _on_escape_unlocked() -> void:
	_rect.color = Color.LIME_GREEN


func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D:
		EncounterManager.player_escaped()
