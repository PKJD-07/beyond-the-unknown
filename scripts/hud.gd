extends CanvasLayer
## On-screen info, built in code so it needs no scene setup.
## Top-left: minimap (minimap.gd). Right of it: cell icon + "n/3", 3 skulls (lives left), room name.
## Top-right: run timer (mm:ss). Bottom centre: trap door hint, only near a door.
## Bottom centre, above the hint: short messages, one at a time, each fades in and out over 2 s.
## Full screen: black fade when the player drops, red flash when caught.
## Every text sits on a dark see-through panel so it reads on any floor.
## End screens and pause are their own scenes.

const FONT_SIZE := 20             # default font; no pixel font in fonts/ yet
const SCREEN_MARGIN := 12         # top-left panels: distance from the screen edge
const PANEL_GAP := 8              # space between the minimap and the status panel
const ICON_SIZE := 24             # cell and skull icons, in px
const PANEL_COLOR := Color(0.0, 0.0, 0.0, 0.55)
const CELL_ICON := preload("res://art/objects/power_cell.png")
const SKULL_ICON := preload("res://art/ui/skull.png")
const SKULL_LOST := Color(1.0, 1.0, 1.0, 0.25)  # faded = this life is lost
const KEY_E_ICON := preload("res://art/ui/key_e.png")
const KEY_Q_ICON := preload("res://art/ui/key_q.png")
const KEY_ICON_SIZE := 28         # key images in the door hint, in px
const HINT_FONT_SIZE := 22
const HINT_MARGIN := 40           # door hint: distance from the bottom of the screen

const MESSAGE_FADE_SECONDS := 0.3  # fade in, and fade out...
const MESSAGE_HOLD_SECONDS := 1.4  # ...with this in between: 2 s per message
const MESSAGE_QUEUE_MAX := 2       # waiting messages; when full, the oldest is dropped
const MESSAGE_MARGIN := 130        # message: distance from the bottom of the screen
const MESSAGE_HINT_GAP := 8        # message: at least this much space above the door hint

const FADE_IN_SECONDS := 0.1   # drop: to black...
const FADE_OUT_SECONDS := 0.3  # ...and back (0.4 s in total)
const FLASH_IN_SECONDS := 0.15  # death flash: to red...
const FLASH_OUT_SECONDS := 0.6  # ...and back
const FLASH_COLOR := Color(0.6, 0.0, 0.0, 0.85)

var _minimap: Minimap
var _cells_label: Label
var _skulls: Array[TextureRect] = []
var _room_label: Label
var _timer_label: Label
var _hint_panel: PanelContainer
var _hint_keys: HBoxContainer  # ready door: [E] Drop  [Q] Lure, with key images
var _hint: Label               # other door text ("Cooling down... 12")
var _fade: ColorRect
var _message_panel: PanelContainer
var _message: Label
var _message_tween: Tween
var _message_queue: Array[String] = []  # messages waiting their turn
var _message_busy := false              # true while a message is on screen
var _flash: ColorRect      # red screen; its text labels are children, so they fade with it
var _flash_lives: Label    # "Lives left: n"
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
	GameManager.second_creature_woke.connect(_on_second_creature_woke)
	GameManager.game_over.connect(_on_game_over)
	_refresh_status()


## Every frame: the timer, and the hint of the trap door the player is near.
func _process(_delta: float) -> void:
	_timer_label.text = GameManager.play_time_text()
	var door := _door_near_player()
	var door_ready := door != null and door.state == TrapDoor.State.READY
	var text := ""
	if door != null and not door_ready:
		text = door.hint_text()
	# Only re-centre the panel when what it shows changes.
	if door_ready != _hint_keys.visible or text != _hint.text:
		_hint_keys.visible = door_ready
		_hint.text = text
		_hint.visible = text != ""
		_place_hint_panel()
	_hint_panel.visible = door_ready or text != ""  # no panel when there is nothing to say


## The trap door the player is next to, or null (also null after the game ends).
func _door_near_player() -> TrapDoor:
	if GameManager.is_over:
		return null
	for node in get_tree().get_nodes_in_group("trap_door"):
		var door := node as TrapDoor
		if door.player_near():
			return door
	return null


## Shrink the hint panel to its content and centre it at the bottom.
func _place_hint_panel() -> void:
	_hint_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, HINT_MARGIN)


## Shrink the message panel to its text and centre it at the bottom, above the hint.
func _place_message_panel() -> void:
	# Top of the hint panel, measured from the bottom of the screen.
	var hint_top := HINT_MARGIN + _hint_panel.size.y
	# Normally MESSAGE_MARGIN; pushed higher if the hint ever gets taller, so they never overlap.
	var margin := maxi(MESSAGE_MARGIN, int(hint_top) + MESSAGE_HINT_GAP)
	_message_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, margin)


func _build_ui() -> void:
	# ---- Top-left: minimap. Added first, so the fades and the death flash draw over it. ----
	_minimap = Minimap.new()
	_minimap.position = Vector2(SCREEN_MARGIN, SCREEN_MARGIN)
	add_child(_minimap)  # its _ready reads the rooms and sets its size

	# ---- Right of the minimap: cells, skulls, room ----
	var status_panel := _make_panel()
	status_panel.position = Vector2(SCREEN_MARGIN + _minimap.size.x + PANEL_GAP, SCREEN_MARGIN)
	add_child(status_panel)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	status_panel.add_child(row)

	row.add_child(_make_icon(CELL_ICON))
	_cells_label = _make_label(FONT_SIZE)
	row.add_child(_cells_label)
	row.add_child(_make_gap())
	for i in GameManager.STARTING_LIVES:
		var skull := _make_icon(SKULL_ICON)
		row.add_child(skull)
		_skulls.append(skull)
	row.add_child(_make_gap())
	_room_label = _make_label(FONT_SIZE)
	row.add_child(_room_label)

	# ---- Top-right: timer ----
	var timer_panel := _make_panel()
	_timer_label = _make_label(FONT_SIZE)
	_timer_label.text = "00:00"
	timer_panel.add_child(_timer_label)
	add_child(timer_panel)
	timer_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 12)
	timer_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN  # grows to the left

	# ---- Bottom centre: door hint ----
	_hint_panel = _make_panel()
	var hint_box := HBoxContainer.new()  # holds the key row and the text; one is shown at a time
	_hint_panel.add_child(hint_box)

	_hint_keys = HBoxContainer.new()
	_hint_keys.add_theme_constant_override("separation", 6)
	_hint_keys.add_child(_make_icon(KEY_E_ICON, KEY_ICON_SIZE))
	_hint_keys.add_child(_make_text("Drop", HINT_FONT_SIZE))
	_hint_keys.add_child(_make_gap())
	_hint_keys.add_child(_make_icon(KEY_Q_ICON, KEY_ICON_SIZE))
	_hint_keys.add_child(_make_text("Lure", HINT_FONT_SIZE))
	hint_box.add_child(_hint_keys)

	_hint = _make_label(HINT_FONT_SIZE)
	_hint.visible = false
	hint_box.add_child(_hint)

	add_child(_hint_panel)
	_hint_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH  # stays centred when the text changes
	_hint_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_place_hint_panel()
	_hint_panel.visible = false

	# ---- Full screen: black for the fall. Added before the message so text stays on top. ----
	_fade = ColorRect.new()
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.color = Color.BLACK
	_fade.modulate.a = 0.0
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)

	# ---- Bottom centre, above the door hint: messages ----
	_message_panel = _make_panel()
	_message = _make_label(30)
	_message.text = "Checkpoint"  # only to size the panel
	_message_panel.add_child(_message)
	add_child(_message_panel)
	_message_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH  # stays centred when the text changes
	_message_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN   # grows upwards, away from the hint
	_place_message_panel()
	_message_panel.visible = false

	# ---- Full screen: red death flash, on top of everything else in the HUD ----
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

	var flash_title := _make_label(64)
	flash_title.text = "IT FOUND YOU"
	flash_box.add_child(flash_title)

	_flash_lives = _make_label(24)
	flash_box.add_child(_flash_lives)


## Dark see-through box with a little padding, so text reads on any background.
func _make_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_COLOR
	style.set_corner_radius_all(4)
	style.set_content_margin_all(8)
	panel.add_theme_stylebox_override("panel", style)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return panel


func _make_label(font_size: int) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


## A label with fixed text (used in the door hint key row).
func _make_text(text: String, font_size: int) -> Label:
	var label := _make_label(font_size)
	label.text = text
	return label


## A square icon, scaled to icon_size whatever the image size is.
func _make_icon(texture: Texture2D, icon_size: int = ICON_SIZE) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = texture
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(icon_size, icon_size)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


## Empty space between groups in the top-left row.
func _make_gap() -> Control:
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(10, 0)
	return gap


func _refresh_status() -> void:
	_cells_label.text = "%d/%d" % [GameManager.cells, GameManager.CELLS_TO_EXIT]
	for i in _skulls.size():
		# Skull i stays bright while the player has more than i lives.
		_skulls[i].modulate = Color.WHITE if i < GameManager.lives else SKULL_LOST
	_room_label.text = GameManager.current_room_name()


## Queue a centre message. Messages show one at a time, in order.
func _show_message(text: String) -> void:
	if _message_queue.size() >= MESSAGE_QUEUE_MAX:
		_message_queue.pop_front()  # too many waiting: drop the oldest
	_message_queue.append(text)
	if not _message_busy:
		_play_next_message()


## Show the next waiting message: fade in, hold, fade out, then the next one.
func _play_next_message() -> void:
	if _message_queue.is_empty():
		_message_busy = false
		_message_panel.visible = false
		return
	_message_busy = true
	_message.text = _message_queue.pop_front()
	_place_message_panel()  # re-size to this text
	_message_panel.modulate.a = 0.0
	_message_panel.visible = true
	_message_tween = create_tween()
	_message_tween.tween_property(_message_panel, "modulate:a", 1.0, MESSAGE_FADE_SECONDS)
	_message_tween.tween_interval(MESSAGE_HOLD_SECONDS)
	_message_tween.tween_property(_message_panel, "modulate:a", 0.0, MESSAGE_FADE_SECONDS)
	_message_tween.tween_callback(_play_next_message)


## Remove the message on screen and everything waiting (death, game over).
func _clear_messages() -> void:
	_message_queue.clear()
	if _message_tween:
		_message_tween.kill()
	_message_busy = false
	_message_panel.visible = false


func _on_checkpoint_saved(room_name: String) -> void:
	_refresh_status()
	_show_message("Checkpoint: %s" % room_name)


func _on_player_died(lives_left: int) -> void:
	_refresh_status()
	_clear_messages()  # the flash has its own text
	_flash_lives.text = "Lives left: %d" % lives_left
	_flash_red()


## Red flash: fade in fast, fade out slower. The respawn runs as before (player.gd).
func _flash_red() -> void:
	if _flash_tween:
		_flash_tween.kill()  # a new death restarts the flash
	_flash.modulate.a = 0.0
	_flash_tween = create_tween()
	_flash_tween.tween_property(_flash, "modulate:a", 1.0, FLASH_IN_SECONDS)
	_flash_tween.tween_property(_flash, "modulate:a", 0.0, FLASH_OUT_SECONDS)


func _on_player_dropped(_position: Vector2, risky: bool) -> void:
	_refresh_status()
	_fade_black()
	if risky:
		_show_message("...right into its lair.")
	else:
		_show_message("You fell into the unknown...")


func _on_creature_gone(_creature: Creature, _seconds: float) -> void:
	_show_message("It fell!")


## Quick fade to black and back.
func _fade_black() -> void:
	var tween := create_tween()
	tween.tween_property(_fade, "modulate:a", 1.0, FADE_IN_SECONDS)
	tween.tween_property(_fade, "modulate:a", 0.0, FADE_OUT_SECONDS)


func _on_cells_changed(collected: int, needed: int) -> void:
	_refresh_status()
	if collected > 0:  # 0 = new game, nothing picked up
		_show_message("Cell %d/%d. It's getting faster." % [collected, needed])


## Queued right after the "Cell 2/3" message.
func _on_second_creature_woke() -> void:
	_show_message("Something else is awake...")


## Queued right after the last cell's message, so it shows next.
func _on_exit_unlocked() -> void:
	_show_message("The exit is powered. RUN.")


## The end screen is its own scene (game_over_screen / win_screen); clear the middle.
func _on_game_over(_won: bool, _reason: String) -> void:
	_clear_messages()
	_minimap.visible = false  # never shows through the end screens
