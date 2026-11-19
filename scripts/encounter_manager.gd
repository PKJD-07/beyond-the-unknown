extends Node
## Add as an Autoload named "EncounterManager"
## (Project > Project Settings > Globals/Autoload).
##
## Owns all encounter rules: the creature brain, player stats, payoffs,
## journal, night changes and win/lose. It has NO visuals. The UI and
## Dev 1's world only call the public functions and listen to the signals.
##
## CONTRACT WITH DEV 1 (world / player):
##   EncounterManager.start_encounter()   -> call when the player meets the creature
##   signal encounter_finished(entry)     -> unfreeze the player, maybe move the creature
##   signal game_over(won, reason)        -> show the end screen
##   EncounterManager.can_escape()        -> true when the exit door should open
##
## CONTRACT WITH UI / AUDIO:
##   signal encounter_started, round_resolved(entry), stats_changed(...),
##   creature_changed_mind -> play sounds, shake the screen, flicker lights

signal encounter_started(encounter_number: int)
signal round_resolved(entry: Dictionary)
signal encounter_finished(entry: Dictionary)
signal stats_changed(health: int, oxygen: int, fragments: int)
signal creature_changed_mind(night: int)
signal escape_unlocked
signal game_over(won: bool, reason: String)

# ---- Tuning knobs (the design person can change these) ----
const MAX_HEALTH := 4
const START_OXYGEN := 14
const FRAGMENTS_TO_ESCAPE := 6
const ENCOUNTERS_PER_NIGHT := 4
const OXYGEN_PER_ENCOUNTER := 1

# Demo shortcut: F9 forces the creature to The Mirror for the live demo.
var demo_mode := true  # Set false before final submission

# Payoff table for the PLAYER: PAYOFFS[player_move][creature_move]
# Shaped like a Prisoner's Dilemma:
#   temptation (attack a trusting creature) > mutual trust > mutual attack > betrayed
var PAYOFFS := {
	CreatureBrain.Move.OFFER: {
		CreatureBrain.Move.OFFER: {"hp": 1, "frag": 1,
			"text": "It accepts your offering. Something glows... a fragment."},
		CreatureBrain.Move.ATTACK: {"hp": -2, "frag": 0,
			"text": "You reach out. It lunges. You were too trusting."},
	},
	CreatureBrain.Move.ATTACK: {
		CreatureBrain.Move.OFFER: {"hp": 0, "frag": 2,
			"text": "It came in peace. You struck first and tore two fragments from it."},
		CreatureBrain.Move.ATTACK: {"hp": -1, "frag": 0,
			"text": "You both strike. Pain, and nothing gained."},
	},
	CreatureBrain.Move.HIDE: {
		CreatureBrain.Move.OFFER: {"hp": 0, "frag": 0,
			"text": "You hide. It waits... then leaves something unreadable behind."},
		CreatureBrain.Move.ATTACK: {"hp": 0, "frag": 0,
			"text": "You hide. Claws scrape the wall inches from your face."},
	},
}

# ---- State ----
var brain: CreatureBrain
var health := MAX_HEALTH
var oxygen := START_OXYGEN
var fragments := 0
var night := 1
var encounter_count := 0
var journal: Array[Dictionary] = []
var in_encounter := false
var awaiting_close := false
var is_over := false
var _escape_announced := false
var mind_locked := false  # true after force_mind(): nights no longer change the mind


func _ready() -> void:
	start_new_game()


func start_new_game(forced_strategy: int = -1) -> void:
	brain = CreatureBrain.new(forced_strategy)
	health = MAX_HEALTH
	oxygen = START_OXYGEN
	fragments = 0
	night = 1
	encounter_count = 0
	journal.clear()
	in_encounter = false
	awaiting_close = false
	is_over = false
	_escape_announced = false
	mind_locked = false
	stats_changed.emit(health, oxygen, fragments)


## Dev 1 calls this. Returns false if an encounter can't start right now.
func start_encounter() -> bool:
	if in_encounter or is_over:
		return false
	in_encounter = true
	awaiting_close = false
	encounter_count += 1
	encounter_started.emit(encounter_count)
	return true


## UI buttons call this with CreatureBrain.Move.OFFER / HIDE / ATTACK.
func choose(player_move: int) -> void:
	if not in_encounter or awaiting_close or is_over:
		return
	var creature_move: int = brain.decide()
	brain.remember(player_move)

	var result: Dictionary = PAYOFFS[player_move][creature_move]
	health = clampi(health + result.hp, 0, MAX_HEALTH)
	fragments += result.frag
	oxygen -= OXYGEN_PER_ENCOUNTER

	var entry := {
		"encounter": encounter_count,
		"night": night,
		"player": player_move,
		"creature": creature_move,
		"hp_change": result.hp,
		"frag_change": result.frag,
		"text": result.text,
	}
	journal.append(entry)
	awaiting_close = true
	round_resolved.emit(entry)
	stats_changed.emit(health, oxygen, fragments)

	if can_escape() and not _escape_announced:
		_escape_announced = true
		escape_unlocked.emit()


## UI "Continue" button calls this after showing the result.
func finish_encounter() -> void:
	if not awaiting_close:
		return
	in_encounter = false
	awaiting_close = false
	var last: Dictionary = journal[-1]
	encounter_finished.emit(last)

	if health <= 0:
		_end(false, "The creature was not what you hoped.")
		return
	if oxygen <= 0:
		_end(false, "Your oxygen ran out in the dark.")
		return

	# A new night: the creature's mind changes. The player must re-learn it.
	if encounter_count % ENCOUNTERS_PER_NIGHT == 0:
		night += 1
		# A forced (demo) mind stays put; the banner and signal still fire.
		if not mind_locked:
			brain.change_mind()
		creature_changed_mind.emit(night)


func can_escape() -> bool:
	return fragments >= FRAGMENTS_TO_ESCAPE


## Dev 1 calls this when the player walks through the unlocked exit.
func player_escaped() -> void:
	if can_escape() and not is_over:
		_end(true, "You escaped. But you never learned what it was.")


## Optional "Name the Mind" feature: a correct guess gives a bonus fragment,
## a wrong guess costs oxygen. Rewards players who read the journal.
func guess_strategy(guess: int) -> bool:
	if is_over:
		return false
	var correct: bool = guess == brain.strategy
	if correct:
		fragments += 1
	else:
		oxygen -= 2
	stats_changed.emit(health, oxygen, fragments)
	if can_escape() and not _escape_announced:
		_escape_announced = true
		escape_unlocked.emit()
	if oxygen <= 0:
		_end(false, "Your oxygen ran out in the dark.")
	return correct


## Demo only: swap the creature's strategy without touching stats or journal.
func force_mind(strategy: int) -> void:
	if not demo_mode:
		return
	brain.strategy = strategy
	mind_locked = true


## F9 works in any scene because this autoload is always in the tree.
func _unhandled_input(event: InputEvent) -> void:
	if not demo_mode:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F9:
		force_mind(CreatureBrain.Strategy.MIRROR)
		print("Demo: mind forced to The Mirror")


func _end(won: bool, reason: String) -> void:
	is_over = true
	in_encounter = false
	game_over.emit(won, reason)
