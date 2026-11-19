extends Area2D
## Exit hatch on the escape pod. Red lights = locked. Switches to the green-light
## picture and pulses once all power cells are collected (GameManager.exit_unlocked).
## Walking in then wins the game.

const LOCKED_TEXTURE := preload("res://art/objects/exit_locked.png")      # red lights
const UNLOCKED_TEXTURE := preload("res://art/objects/exit_unlocked.png")  # green lights
const PULSE_SECONDS := 0.5  # half of one pulse (dim, then bright)
const LOCKED_GLOW := Color(1.0, 0.15, 0.1)   # red light in the dark
const UNLOCKED_GLOW := Color(0.2, 1.0, 0.35) # green light in the dark

@onready var _look: Sprite2D = $Look  # 96x96 hatch picture
@onready var _glow: PointLight2D = $Glow  # light around the hatch


func _ready() -> void:
	add_to_group("exit_door")  # the minimap finds the exit by this group
	_look.texture = LOCKED_TEXTURE
	_glow.color = LOCKED_GLOW
	body_entered.connect(_on_body_entered)
	GameManager.exit_unlocked.connect(_on_exit_unlocked)


func _on_exit_unlocked() -> void:
	_look.texture = UNLOCKED_TEXTURE
	_glow.color = UNLOCKED_GLOW
	# Loop forever: fade to half and back, so the player notices it.
	var tween := create_tween().set_loops()
	tween.tween_property(_look, "modulate:a", 0.5, PULSE_SECONDS)
	tween.tween_property(_look, "modulate:a", 1.0, PULSE_SECONDS)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and GameManager.can_exit():
		GameManager.player_escaped()
