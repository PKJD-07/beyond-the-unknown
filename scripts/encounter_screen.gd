extends CanvasLayer
## Placeholder encounter UI, built entirely in code so it works with no scene
## setup: add a CanvasLayer to your main scene and attach this script.
## The Art/UI person can later replace it with a styled scene. Keep the same
## calls to EncounterManager and it will keep working.

var _panel: PanelContainer
var _title: Label
var _story: Label
var _buttons: HBoxContainer
var _continue: Button
var _stats: Label
var _journal: RichTextLabel
var _night_banner: Label
var _banner_tween: Tween
var _name_button: Button        # "Name the Mind", shown next to Continue
var _guess_buttons: HBoxContainer  # The Mirror / The Grudge / The Chaos
var _last_guess_night := 0      # night of the last guess (0 = no guess yet)

const BANNER_SECONDS := 2.0


func _ready() -> void:
	layer = 10
	_build_ui()
	EncounterManager.encounter_started.connect(_on_encounter_started)
	EncounterManager.round_resolved.connect(_on_round_resolved)
	EncounterManager.stats_changed.connect(_on_stats_changed)
	EncounterManager.creature_changed_mind.connect(_on_changed_mind)
	EncounterManager.game_over.connect(_on_game_over)
	_on_stats_changed(EncounterManager.health, EncounterManager.oxygen, EncounterManager.fragments)
	_panel.visible = false


func _build_ui() -> void:
	_stats = Label.new()
	_stats.position = Vector2(16, 12)
	add_child(_stats)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.custom_minimum_size = Vector2(620, 380)
	_panel.position = Vector2(-310, -190)
	add_child(_panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	_panel.add_child(box)

	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_title)

	_story = Label.new()
	_story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_story.custom_minimum_size = Vector2(580, 60)
	box.add_child(_story)

	_buttons = HBoxContainer.new()
	_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(_buttons)
	for move in [CreatureBrain.Move.OFFER, CreatureBrain.Move.HIDE, CreatureBrain.Move.ATTACK]:
		var b := Button.new()
		b.text = CreatureBrain.MOVE_NAMES[move]
		b.custom_minimum_size = Vector2(150, 44)
		b.pressed.connect(EncounterManager.choose.bind(move))
		_buttons.add_child(b)

	# Row with Continue and Name the Mind side by side.
	var after_row := HBoxContainer.new()
	after_row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(after_row)

	_continue = Button.new()
	_continue.text = "Continue"
	_continue.pressed.connect(_on_continue)
	after_row.add_child(_continue)

	_name_button = Button.new()
	_name_button.text = "Name the Mind"
	_name_button.pressed.connect(_on_name_pressed)
	after_row.add_child(_name_button)

	# One button per strategy. Hidden until "Name the Mind" is clicked.
	_guess_buttons = HBoxContainer.new()
	_guess_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(_guess_buttons)
	for i in CreatureBrain.STRATEGY_NAMES.size():
		var g := Button.new()
		g.text = CreatureBrain.STRATEGY_NAMES[i]
		g.custom_minimum_size = Vector2(150, 44)
		g.pressed.connect(_on_guess.bind(i))
		_guess_buttons.add_child(g)
	_guess_buttons.visible = false

	var jt := Label.new()
	jt.text = "JOURNAL: what it did"
	box.add_child(jt)

	_journal = RichTextLabel.new()
	_journal.bbcode_enabled = true
	_journal.custom_minimum_size = Vector2(580, 120)
	_journal.scroll_following = true
	box.add_child(_journal)

	# Night banner. Added last so it draws on top of the panel.
	_night_banner = Label.new()
	_night_banner.set_anchors_preset(Control.PRESET_FULL_RECT)
	_night_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_night_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_night_banner.add_theme_font_size_override("font_size", 48)
	_night_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE  # clicks pass through to buttons
	_night_banner.visible = false
	add_child(_night_banner)


func _on_encounter_started(n: int) -> void:
	_panel.visible = true
	_title.text = "ENCOUNTER %d  ·  NIGHT %d" % [n, EncounterManager.night]
	# Encounter 1 is a tutorial that explains the three moves.
	if n == 1:
		_story.text = "Something is here. OFFER to trust it, HIDE to stay safe, ATTACK to take fragments by force. It remembers what you do. Watch the JOURNAL below to learn how it thinks."
	else:
		_story.text = "It is here. It watches you. What do you do?"
	_buttons.visible = true
	_continue.visible = false
	_name_button.visible = false
	_guess_buttons.visible = false
	_refresh_journal()


func _on_round_resolved(entry: Dictionary) -> void:
	_story.text = entry.text
	_buttons.visible = false
	_continue.visible = true
	_name_button.visible = true
	# Only one guess per night: disabled if we already guessed this night.
	_name_button.disabled = _last_guess_night == EncounterManager.night
	_refresh_journal()


func _on_continue() -> void:
	_panel.visible = false
	_guess_buttons.visible = false
	EncounterManager.finish_encounter()


func _on_name_pressed() -> void:
	_guess_buttons.visible = true


func _on_guess(index: int) -> void:
	_last_guess_night = EncounterManager.night
	_guess_buttons.visible = false
	_name_button.disabled = true
	var correct: bool = EncounterManager.guess_strategy(index)
	# A wrong guess can end the game; then the game over text must stay.
	if EncounterManager.is_over:
		return
	_story.text = "Correct! +1 fragment" if correct else "Wrong. -2 oxygen"


func _on_stats_changed(hp: int, o2: int, frag: int) -> void:
	_stats.text = "Health %d/%d    Oxygen %d    Fragments %d/%d" % [
		hp, EncounterManager.MAX_HEALTH, o2, frag, EncounterManager.FRAGMENTS_TO_ESCAPE]


func _on_changed_mind(night: int) -> void:
	_night_banner.text = "NIGHT %d: it feels different" % night
	_night_banner.visible = true
	# Stop an older banner timer so it can't hide this new one early.
	if _banner_tween:
		_banner_tween.kill()
	# Wait 2 seconds, then hide the banner.
	_banner_tween = create_tween()
	_banner_tween.tween_interval(BANNER_SECONDS)
	_banner_tween.tween_callback(_night_banner.hide)


func _on_game_over(won: bool, reason: String) -> void:
	_panel.visible = true
	_buttons.visible = false
	_continue.visible = false
	_name_button.visible = false
	_guess_buttons.visible = false
	_last_guess_night = 0  # next game starts at night 1 again
	_title.text = "YOU ESCAPED" if won else "LOST TO THE UNKNOWN"
	_story.text = "%s\n\nIts mind was: %s\n%s" % [
		reason, EncounterManager.brain.strategy_name(), EncounterManager.brain.strategy_theory()]


func _refresh_journal() -> void:
	var lines := PackedStringArray()
	for e in EncounterManager.journal:
		var c := "green" if e.creature == CreatureBrain.Move.OFFER else "red"
		lines.append("N%d #%d  You: %s   It: [color=%s]%s[/color]" % [
			e.night, e.encounter, CreatureBrain.MOVE_NAMES[e.player], c,
			CreatureBrain.MOVE_NAMES[e.creature]])
	_journal.text = "\n".join(lines)
