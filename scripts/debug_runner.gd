extends Node
## Test harness so Dev 2 can work before Dev 1's world exists.
## Make a scene: Node (this script) + child CanvasLayer (encounter_screen.gd).
## Run it, then:
##   E = start an encounter      X = escape (if unlocked)      R = restart
##   1/2/3 = force the creature's strategy (Mirror/Grudge/Chaos) and restart
##   G = print the current strategy (cheat, for testing only)

func _ready() -> void:
	EncounterManager.game_over.connect(func(won, reason): print("GAME OVER won=", won, " ", reason))
	EncounterManager.escape_unlocked.connect(func(): print("Exit unlocked! Press X."))
	print("Debug runner ready. Press E to start an encounter.")


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.keycode:
		KEY_E:
			EncounterManager.start_encounter()
		KEY_X:
			EncounterManager.player_escaped()
		KEY_R:
			EncounterManager.start_new_game()
			print("Restarted")
		KEY_1, KEY_2, KEY_3:
			EncounterManager.start_new_game(event.keycode - KEY_1)
			print("Restarted with ", EncounterManager.brain.strategy_name())
		KEY_G:
			print("Creature mind: ", EncounterManager.brain.strategy_name())
