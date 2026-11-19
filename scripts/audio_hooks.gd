extends Node
## Audio hooks: one place where sounds will be played for encounter events.
## Meant to be an Autoload (added by Dev 1). Handlers are empty for now;
## each comment says which sound goes there once audio/ has the files.


func _ready() -> void:
	# Listen to the encounter system. These signals are in docs/CONTRACT.md.
	EncounterManager.round_resolved.connect(_on_round_resolved)
	EncounterManager.creature_changed_mind.connect(_on_creature_changed_mind)
	EncounterManager.escape_unlocked.connect(_on_escape_unlocked)
	EncounterManager.game_over.connect(_on_game_over)


## A round finished. entry holds "player" and "creature" moves (CreatureBrain.Move).
func _on_round_resolved(entry: Dictionary) -> void:
	print("AudioHooks: ", "_on_round_resolved")
	if entry.creature == CreatureBrain.Move.ATTACK:
		pass  # Creature attacked: play hit sound + screen shake.
	elif entry.creature == CreatureBrain.Move.OFFER:
		pass  # Creature offered: play soft chime.

	if entry.player == CreatureBrain.Move.ATTACK:
		pass  # Player attacked: play player swing sound.
	elif entry.player == CreatureBrain.Move.HIDE:
		pass  # Player hid: play rustle / breathing sound.


## The creature may have switched strategy for a new night.
func _on_creature_changed_mind(night: int) -> void:
	print("AudioHooks: ", "_on_creature_changed_mind")
	pass  # New night: play low rumble + light flicker hum. (night = new night number)


## Player has enough fragments; the exit door opens.
func _on_escape_unlocked() -> void:
	print("AudioHooks: ", "_on_escape_unlocked")
	pass  # Play door unlock / alarm-off sound.


## The game ended. won = true if the player escaped.
func _on_game_over(won: bool, reason: String) -> void:
	print("AudioHooks: ", "_on_game_over")
	if won:
		pass  # Play escape / victory sting.
	else:
		pass  # Play death sting, stop ambient music. (reason = why the player lost)
