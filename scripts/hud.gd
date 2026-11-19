extends CanvasLayer
## On-screen info, built in code so it needs no scene setup.
## Top-left: room, deaths in this room, power cells.
## Center: short messages ("Checkpoint", "It fell!").
## Bottom: trap door hint. Full screen: black fade when the player drops,
## red flash when the player is caught. End screens and pause are their own scenes.

const MESSAGE_SECONDS := 1.5
const FADE_IN_SECONDS := 0.1   # to black...
const FADE_OUT_SECONDS := 0.3  # ...and back (0.4 s in total)
const FLASH_IN_SECONDS := 0.15  # death flash: to red...
const FLASH_OUT_SECONDS := 0.6  # ...and back
const FLASH_COLOR := Color(0.6, 0.0, 0.0, 0.85)

var _status: Label
var _hint: Label
var _fade: ColorRect
var _message: Label
var _message_tween: Tween
var _flash: ColorRect      # red screen; its text labels are children, so they fade with it
var _flash_deaths: Label   # "Deaths in this room: n/3"
var _flash_tween: Tween


func _ready() -> void:
	layer = 10
	_build_ui()
	GameManager.checkpoint_saved.connect(_on_checkpoint_saved)
	GameManager.player_died.connect(_on_player_died)
	GameManager.player_dropped.connect(_on_player_dropped)
	GameManager.creature_gone.connect(_on_creature_gone)
	GameManager.cells_changed.connect(_on_cells_changed)
	GameManager.exit_unlocked.connect(_on_exit_unlocked)
	GameManager.game_over.connect(_on_game_over)
	_refresh_status()


## Every frame: show the hint of the trap door the player is near, if any.
func _process(_delta: float) -> void:
	_hint.text = ""
	if GameManager.is_over:
		return
	for node in get_tree().get_nodes_in_group("trap_door"):
		var door := node as TrapDoor
		if door.player_near():
			_hint.text = door.hint_text()
			return


func _build_ui() -> void:
	_status = Label.new()
	_status.position = Vector2(16, 12)
	add_child(_status)

	_hint = Label.new()
	_hint.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_hint.offset_bottom = -40.0  # a little above the bottom edge
	_hint.add_theme_font_size_override("font_size", 22)
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hint)

	# Black screen for the fall. Added before the message so text stays on top.
	_fade = ColorRect.new()
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.color = Color.BLACK
	_fade.modulate.a = 0.0
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)

	_message = Label.new()
	_message.set_anchors_preset(Control.PRESET_FULL_RECT)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_message.add_theme_font_size_override("font_size", 32)
	_message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_message.visible = false
	add_child(_message)

	# Red death flash, on top of everything else in the HUD.
	_flash = ColorRect.new()
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.color = FLASH_COLOR
	_flash.modulate.a = 0.0
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)

	var flash_box := VBoxContainer.new()
	flash_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash_box.alignment = BoxContainer.ALIGNMENT_CENTER
	flash_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.add_child(flash_box)

	var flash_title := Label.new()
	flash_title.text = "IT FOUND YOU"
	flash_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	flash_title.add_theme_font_size_override("font_size", 64)
	flash_box.add_child(flash_title)

	_flash_deaths = Label.new()
	_flash_deaths.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_flash_deaths.add_theme_font_size_override("font_size", 24)
	flash_box.add_child(_flash_deaths)


func _refresh_status() -> void:
	_status.text = "Room: %s    Deaths here: %d/%d    Cells: %d/%d" % [
		GameManager.current_room_name(), GameManager.deaths_here(), GameManager.DEATHS_TO_LOSE,
		GameManager.cells, GameManager.CELLS_TO_EXIT]


## Show a message in the middle of the screen for a moment.
func _show_message(text: String) -> void:
	_message.text = text
	_message.visible = true
	# Stop an older timer so it can't hide this new message early.
	if _message_tween:
		_message_tween.kill()
	_message_tween = create_tween()
	_message_tween.tween_interval(MESSAGE_SECONDS)
	_message_tween.tween_callback(_message.hide)


func _on_checkpoint_saved(room_name: String) -> void:
	_refresh_status()
	_show_message("Checkpoint: %s" % room_name)


func _on_player_died(deaths_here: int) -> void:
	_refresh_status()
	_message.visible = false  # the flash has its own text
	_flash_deaths.text = "Deaths in this room: %d/%d" % [deaths_here, GameManager.DEATHS_TO_LOSE]
	_flash_red()


func _on_player_dropped(_position: Vector2, risky: bool) -> void:
	_refresh_status()
	_fade_black()
	if risky:
		_show_message("...right into its lair.")
	else:
		_show_message("You fell into the unknown...")


func _on_creature_gone(_seconds: float) -> void:
	_show_message("It fell!")


## Red flash: fade in fast, fade out slower. The respawn runs as before (player.gd).
func _flash_red() -> void:
	if _flash_tween:
		_flash_tween.kill()  # a new death restarts the flash
	_flash.modulate.a = 0.0
	_flash_tween = create_tween()
	_flash_tween.tween_property(_flash, "modulate:a", 1.0, FLASH_IN_SECONDS)
	_flash_tween.tween_property(_flash, "modulate:a", 0.0, FLASH_OUT_SECONDS)


## Quick fade to black and back.
func _fade_black() -> void:
	var tween := create_tween()
	tween.tween_property(_fade, "modulate:a", 1.0, FADE_IN_SECONDS)
	tween.tween_property(_fade, "modulate:a", 0.0, FADE_OUT_SECONDS)


func _on_cells_changed(collected: int, needed: int) -> void:
	_refresh_status()
	if collected > 0:  # 0 = new game, nothing picked up
		_show_message("Cell %d/%d. It's getting faster." % [collected, needed])


## Comes right after the last cell's message, so it replaces it.
func _on_exit_unlocked() -> void:
	_show_message("The exit is powered. RUN.")


## The end screen is its own scene (game_over_screen / win_screen); just clear the middle.
func _on_game_over(_won: bool, _reason: String) -> void:
	_message.visible = false
