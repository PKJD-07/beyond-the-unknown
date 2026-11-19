extends Area2D
## Exit door. Grey = locked. Turns green and pulses once all power cells
## are collected (GameManager.exit_unlocked). Walking in then wins the game.

const LOCKED_COLOR := Color.DIM_GRAY
const UNLOCKED_COLOR := Color(0.2, 0.9, 0.3)  # green
const PULSE_SECONDS := 0.5                     # half of one pulse (dim, then bright)

@onready var _look: ColorRect = $Look


func _ready() -> void:
	_look.color = LOCKED_COLOR
	body_entered.connect(_on_body_entered)
	GameManager.exit_unlocked.connect(_on_exit_unlocked)


func _on_exit_unlocked() -> void:
	_look.color = UNLOCKED_COLOR
	# Loop forever: fade to half and back, so the player notices it.
	var tween := create_tween().set_loops()
	tween.tween_property(_look, "modulate:a", 0.5, PULSE_SECONDS)
	tween.tween_property(_look, "modulate:a", 1.0, PULSE_SECONDS)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and GameManager.can_exit():
		GameManager.player_escaped()
