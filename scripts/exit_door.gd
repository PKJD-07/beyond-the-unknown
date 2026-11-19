extends Area2D
## Exit door. Grey = locked. Unlocking with power cells comes in Phase D.
## Walking in only wins once GameManager.can_exit() is true.

const LOCKED_COLOR := Color.DIM_GRAY

@onready var _look: ColorRect = $Look


func _ready() -> void:
	_look.color = LOCKED_COLOR
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and GameManager.can_exit():
		GameManager.player_escaped()
