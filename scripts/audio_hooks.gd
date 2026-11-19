extends Node
## Audio hooks: one place where sounds will be played for game events.
## Autoload "AudioHooks". Handlers are empty for now; each comment says
## which sound goes there once audio/ has the files.


func _ready() -> void:
	# Signals are listed in docs/CONTRACT.md.
	GameManager.checkpoint_saved.connect(_on_checkpoint_saved)
	GameManager.player_died.connect(_on_player_died)
	GameManager.player_dropped.connect(_on_player_dropped)
	GameManager.creature_gone.connect(_on_creature_gone)
	GameManager.exit_unlocked.connect(_on_exit_unlocked)
	GameManager.game_over.connect(_on_game_over)


func _on_checkpoint_saved(_room_name: String) -> void:
	pass  # Soft beep: checkpoint saved.


func _on_player_died(_deaths_here: int) -> void:
	pass  # Monster screech + hit sound.


func _on_player_dropped(_position: Vector2, risky: bool) -> void:
	if risky:
		pass  # Falling sound + monster growl (landed in its room).
	else:
		pass  # Falling sound.


func _on_creature_gone(_seconds: float) -> void:
	pass  # Monster falling scream.


func _on_exit_unlocked() -> void:
	pass  # Door unlock / alarm-off sound.


func _on_game_over(won: bool, _reason: String) -> void:
	if won:
		pass  # Escape / victory sting.
	else:
		pass  # Death sting, stop ambient music.
