class_name PowerCell
extends Area2D
## A power cell pickup. Glows and pulses slowly.
## When the player touches it: GameManager.collect_cell(), a short pop, then it is freed.
## Cells are not respawned on death; restarting reloads the scene, which brings them back.

const PULSE_SECONDS := 0.8   # half of one slow pulse (grow, then shrink)
const PULSE_SCALE := 1.2     # how big the pulse gets
const POP_SECONDS := 0.25    # pickup animation length
const POP_SCALE := 2.5       # how big the pop gets while it fades out

var _taken := false          # true once picked up, so it can't count twice
var _pulse: Tween

@onready var _look: Node2D = $Look  # holds the soft yellow glow and the cell sprite


func _ready() -> void:
	add_to_group("power_cell")
	body_entered.connect(_on_body_entered)
	_start_pulse()


## True once picked up (the minimap stops showing it before the pop ends).
func is_taken() -> bool:
	return _taken


## Loop forever: grow and brighten, then shrink and dim.
func _start_pulse() -> void:
	_pulse = create_tween().set_loops()
	_pulse.tween_property(_look, "scale", Vector2.ONE * PULSE_SCALE, PULSE_SECONDS)
	_pulse.parallel().tween_property(_look, "modulate:a", 1.0, PULSE_SECONDS)
	_pulse.tween_property(_look, "scale", Vector2.ONE, PULSE_SECONDS)
	_pulse.parallel().tween_property(_look, "modulate:a", 0.6, PULSE_SECONDS)


func _on_body_entered(body: Node2D) -> void:
	if _taken or GameManager.is_over or not body.is_in_group("player"):
		return
	_taken = true
	GameManager.collect_cell()
	_pop()


## Scale up and fade out, then remove the cell.
func _pop() -> void:
	_pulse.kill()
	set_deferred("monitoring", false)  # can't change physics during body_entered
	var tween := create_tween()
	tween.tween_property(_look, "scale", Vector2.ONE * POP_SCALE, POP_SECONDS)
	tween.parallel().tween_property(_look, "modulate:a", 0.0, POP_SECONDS)
	tween.tween_callback(queue_free)
