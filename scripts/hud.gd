extends CanvasLayer
## On-screen info, built in code so it needs no scene setup.
## Top-left: room, deaths in this room, power cells.
## Center: short messages ("Checkpoint", "Caught!") and the end screen.

const MESSAGE_SECONDS := 1.5

var _status: Label
var _message: Label
var _message_tween: Tween
var _end_panel: PanelContainer
var _end_title: Label
var _end_text: Label


func _ready() -> void:
	layer = 10
	_build_ui()
	GameManager.checkpoint_saved.connect(_on_checkpoint_saved)
	GameManager.player_died.connect(_on_player_died)
	GameManager.cells_changed.connect(_on_cells_changed)
	GameManager.game_over.connect(_on_game_over)
	_refresh_status()


func _build_ui() -> void:
	_status = Label.new()
	_status.position = Vector2(16, 12)
	add_child(_status)

	_message = Label.new()
	_message.set_anchors_preset(Control.PRESET_FULL_RECT)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_message.add_theme_font_size_override("font_size", 32)
	_message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_message.visible = false
	add_child(_message)

	_end_panel = PanelContainer.new()
	_end_panel.set_anchors_preset(Control.PRESET_CENTER)
	_end_panel.custom_minimum_size = Vector2(480, 200)
	_end_panel.position = Vector2(-240, -100)
	_end_panel.visible = false
	add_child(_end_panel)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	_end_panel.add_child(box)

	_end_title = Label.new()
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_title.add_theme_font_size_override("font_size", 36)
	box.add_child(_end_title)

	_end_text = Label.new()
	_end_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_end_text)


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
	_show_message("Caught! %d/%d in this room" % [deaths_here, GameManager.DEATHS_TO_LOSE])


func _on_cells_changed(_collected: int, _needed: int) -> void:
	_refresh_status()


func _on_game_over(won: bool, reason: String) -> void:
	_message.visible = false
	_end_title.text = "YOU ESCAPED" if won else "GAME OVER"
	_end_text.text = "%s\n\nPress R to restart" % reason
	_end_panel.visible = true
