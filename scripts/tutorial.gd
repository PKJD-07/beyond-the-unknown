extends CanvasLayer
## First-run help, built in code like the HUD. Only in the first run of the session.
## 1. Trap door panel: TUTORIAL_DELAY_SECONDS after the first run starts, pause and explain E and Q.
##    "Got it", Enter or Esc closes it and unpauses.
## 2. Cell hint: the first time a power cell is on screen, a 3 s message (no pause).
## The flags live in GameManager, so Restart / Play again / Title never show them again.
## main.tscn sets process_mode Always on this node, so the panel works while the game is paused.

const THEME := preload("res://scenes/ui_theme.tres")
const KEY_E_ICON := preload("res://art/ui/key_e.png")
const KEY_Q_ICON := preload("res://art/ui/key_q.png")
const KEY_ICON_SIZE := 36
const TEXT_WIDTH := 460         # panel text wraps at this width, in px
const HINT_MARGIN := 60         # cell hint: distance from the top of the screen
const HINT_FADE_SECONDS := 0.3  # cell hint fades in and out this fast

var _panel_root: Control   # dim + panel, hidden until the tutorial opens
var _got_it: Button
var _hint_panel: PanelContainer
var _hint_tween: Tween


func _ready() -> void:
	layer = 25  # above the HUD (10), end screens (15) and pause menu (20)
	_build_panel()
	_build_hint()
	GameManager.player_died.connect(_on_player_died)
	GameManager.game_over.connect(_on_game_over)
	if GameManager.is_first_run() and not GameManager.tutorial_seen:
		# Wait a moment so the player sees Crew Quarters first.
		# false = the timer stops while the game is paused (pause menu).
		var timer := get_tree().create_timer(GameManager.TUTORIAL_DELAY_SECONDS, false)
		timer.timeout.connect(_on_tutorial_timer)


## Start of the first run, after TUTORIAL_DELAY_SECONDS: open the trap door panel.
func _on_tutorial_timer() -> void:
	if GameManager.is_over or GameManager.tutorial_seen:
		return
	_open_panel()


## Every frame (also while paused, so check first): is it time for the cell hint?
func _process(_delta: float) -> void:
	if get_tree().paused or GameManager.is_over or not GameManager.is_first_run():
		return
	if not GameManager.cell_hint_seen and _cell_on_screen():
		_show_cell_hint()


## True when any power cell is inside the camera view.
func _cell_on_screen() -> bool:
	# The canvas transform turns world positions into screen positions (it follows the camera).
	var to_screen := get_viewport().get_canvas_transform()
	var screen := get_viewport().get_visible_rect()
	for cell in get_tree().get_nodes_in_group("power_cell"):
		if screen.has_point(to_screen * (cell as Node2D).global_position):
			return true
	return false


# ---- Trap door panel ----

func _open_panel() -> void:
	GameManager.tutorial_seen = true
	GameManager.tutorial_open = true
	get_tree().paused = true
	_panel_root.visible = true
	_got_it.grab_focus()  # Enter presses it


## Close the panel and let the game run again. Safe to call when it is already closed.
func _close_panel() -> void:
	if not _panel_root.visible:
		return
	_panel_root.visible = false
	GameManager.tutorial_open = false
	get_tree().paused = false


## Esc closes the panel too (the pause menu ignores Esc while it is open).
func _unhandled_input(event: InputEvent) -> void:
	if _panel_root.visible and event.is_action_pressed("pause"):
		_close_panel()
		get_viewport().set_input_as_handled()  # so this Esc does not also open the pause menu


func _on_player_died(_lives_left: int) -> void:
	_close_panel()


func _on_game_over(_won: bool, _reason: String) -> void:
	_close_panel()
	_hide_cell_hint()


func _build_panel() -> void:
	_panel_root = Control.new()
	_panel_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel_root.theme = THEME  # dark panel with a red border, dark buttons
	add_child(_panel_root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.5)
	_panel_root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel_root.add_child(center)

	var panel := PanelContainer.new()
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)

	var heading := _make_label("TRAP DOORS", 32)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(heading)

	box.add_child(_make_key_row(KEY_E_ICON, "Stand on it and drop through to escape the creature. You land in another room."))
	box.add_child(_make_key_row(KEY_Q_ICON, "Open it as a lure. If the creature walks onto it, it falls and disappears for a while."))
	box.add_child(_make_label("Trap doors need %d s to recharge. Some lead straight into its lair..." % GameManager.DOOR_COOLDOWN_SECONDS, 18))

	_got_it = Button.new()
	_got_it.text = "Got it"
	_got_it.custom_minimum_size = Vector2(180, 44)
	_got_it.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_got_it.add_theme_font_size_override("font_size", 22)
	_got_it.pressed.connect(_close_panel)
	box.add_child(_got_it)

	_panel_root.visible = false


## One line of the panel: key image on the left, wrapped text on the right.
func _make_key_row(texture: Texture2D, text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var icon := TextureRect.new()
	icon.texture = texture
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(KEY_ICON_SIZE, KEY_ICON_SIZE)
	row.add_child(icon)
	row.add_child(_make_label(text, 20))
	return row


## Label that wraps at TEXT_WIDTH.
func _make_label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(TEXT_WIDTH, 0)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	return label


# ---- Cell hint ----

func _build_hint() -> void:
	_hint_panel = PanelContainer.new()
	_hint_panel.theme = THEME
	_hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := Label.new()
	label.text = "Power cell - collect all %d to power the Escape Pod." % GameManager.CELLS_TO_EXIT
	label.add_theme_font_size_override("font_size", 22)
	_hint_panel.add_child(label)
	add_child(_hint_panel)
	_hint_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH  # stays centred
	_hint_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, HINT_MARGIN)
	_hint_panel.visible = false


## Fade in, hold, fade out: CELL_HINT_SECONDS in total. The game keeps running.
func _show_cell_hint() -> void:
	GameManager.cell_hint_seen = true
	_hint_panel.modulate.a = 0.0
	_hint_panel.visible = true
	_hint_tween = create_tween()
	_hint_tween.set_pause_mode(Tween.TWEEN_PAUSE_STOP)  # freezes while the game is paused
	_hint_tween.tween_property(_hint_panel, "modulate:a", 1.0, HINT_FADE_SECONDS)
	_hint_tween.tween_interval(GameManager.CELL_HINT_SECONDS - 2 * HINT_FADE_SECONDS)
	_hint_tween.tween_property(_hint_panel, "modulate:a", 0.0, HINT_FADE_SECONDS)
	_hint_tween.tween_callback(_hide_cell_hint)


func _hide_cell_hint() -> void:
	if _hint_tween:
		_hint_tween.kill()
	_hint_panel.visible = false
