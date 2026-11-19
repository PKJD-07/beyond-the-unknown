extends Area2D
## Exit door. Grey while locked, green once escape_unlocked fires.
## Walking in with enough fragments ends the game as a win.

const LOCKED_COLOR := Color.DIM_GRAY
const OPEN_COLOR := Color.LIME_GREEN

@onready var _look: ColorRect = $Look


func _ready() -> void:
	_look.color = LOCKED_COLOR
	body_entered.connect(_on_body_entered)
	EncounterManager.escape_unlocked.connect(_on_escape_unlocked)
	# The signal fires only once, so check in case it already happened.
	if EncounterManager.can_escape():
		_on_escape_unlocked()


func _on_escape_unlocked() -> void:
	_look.color = OPEN_COLOR


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and EncounterManager.can_escape():
		EncounterManager.player_escaped()
