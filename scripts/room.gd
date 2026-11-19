extends Area2D
## One room of the station. Tells GameManager when the player walks in,
## and tells a monster which room it is in. Child Marker2D "Checkpoint" is the respawn point,
## child Marker2D "Landing" is where trap doors drop the player.
## The area is smaller than the floor, so the player can never touch
## two rooms at once while standing in a doorway.


func _ready() -> void:
	add_to_group("room")
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		GameManager.enter_room(self)
	elif body is Creature:
		(body as Creature).room = self  # each monster remembers its own room


## Where the player respawns in this room.
func checkpoint_position() -> Vector2:
	return $Checkpoint.global_position


## Where the player lands after dropping through a trap door into this room.
func landing_position() -> Vector2:
	return $Landing.global_position


## True if a world position is inside this room's area.
func contains_point(point: Vector2) -> bool:
	var box := $CollisionShape2D.shape as RectangleShape2D
	var local := to_local(point)
	return absf(local.x) <= box.size.x / 2 and absf(local.y) <= box.size.y / 2
