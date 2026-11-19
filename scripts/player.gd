extends CharacterBody2D
## The player. Top-down, 8-direction movement with WASD or the arrow keys.
## Freezes during an encounter and after the game ends (see CONTRACT.md).

@export var speed := 150.0  # creature is 70 on night 1, so we can outrun it


func _ready() -> void:
	add_to_group("player")  # creature and exit door find us by this group


func _physics_process(_delta: float) -> void:
	if EncounterManager.in_encounter or EncounterManager.is_over:
		velocity = Vector2.ZERO
		return
	# get_vector gives a direction of length <= 1, so diagonals aren't faster.
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * speed
	move_and_slide()
