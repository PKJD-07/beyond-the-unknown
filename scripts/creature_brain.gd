class_name CreatureBrain
extends RefCounted
## The creature's hidden "mind". It picks a move each encounter using one of
## three classic repeated-Prisoner's-Dilemma strategies. The player never sees
## which one is active and has to infer it from the journal.

enum Move { OFFER, HIDE, ATTACK }        # OFFER = cooperate, ATTACK = defect
enum Strategy { MIRROR, GRUDGE, CHAOS }

const MOVE_NAMES := ["Offer", "Hide", "Attack"]
const STRATEGY_NAMES := ["The Mirror", "The Grudge", "The Chaos"]
const STRATEGY_THEORY := [
	"Tit-for-Tat: starts friendly, then copies your last move.",
	"Grim Trigger: friendly until you attack once, then hostile forever.",
	"Random: 50/50 every time. Trust is pointless, exploit it.",
]

var strategy: int = Strategy.MIRROR
var _player_history: Array[int] = []
var _betrayed := false
var _rng := RandomNumberGenerator.new()


func _init(start_strategy: int = -1) -> void:
	_rng.randomize()
	if start_strategy < 0:
		strategy = _rng.randi_range(0, Strategy.size() - 1)
	else:
		strategy = start_strategy


## Called BEFORE the creature sees the player's move (simultaneous choice).
## The creature itself never hides; it only offers or attacks.
func decide() -> int:
	match strategy:
		Strategy.MIRROR:
			if _player_history.is_empty():
				return Move.OFFER
			# Hiding counts as harmless, so only an attack gets mirrored.
			return Move.ATTACK if _player_history[-1] == Move.ATTACK else Move.OFFER
		Strategy.GRUDGE:
			return Move.ATTACK if _betrayed else Move.OFFER
		_:
			return Move.OFFER if _rng.randf() < 0.5 else Move.ATTACK


## Called AFTER the round so the creature remembers what the player did.
func remember(player_move: int) -> void:
	_player_history.append(player_move)
	if player_move == Move.ATTACK:
		_betrayed = true


## Switches to a different strategy (used at the start of a new "night").
## Clears the grudge so the new mind starts fresh.
func change_mind() -> void:
	var options: Array[int] = []
	for s in Strategy.size():
		if s != strategy:
			options.append(s)
	strategy = options[_rng.randi_range(0, options.size() - 1)]
	_betrayed = false


func strategy_name() -> String:
	return STRATEGY_NAMES[strategy]


func strategy_theory() -> String:
	return STRATEGY_THEORY[strategy]
