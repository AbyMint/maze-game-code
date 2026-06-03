extends Control


signal move_forward_requested()
signal move_back_requested()
signal rotate_left_requested()
signal rotate_right_requested()
signal view_requested()
signal camera_rotate_requested()
signal exit_requested()

const SWIPE_THRESHOLD := 48.0

var swipe_active := false
var swipe_start := Vector2.ZERO

var info_panel: PanelContainer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	_build_controls()


func _build_controls() -> void:
	var menu_bar := HBoxContainer.new()
	menu_bar.anchor_left = 1.0
	menu_bar.anchor_top = 0.0
	menu_bar.anchor_right = 1.0
	menu_bar.anchor_bottom = 0.0
	menu_bar.offset_left = -250.0
	menu_bar.offset_top = 16.0
	menu_bar.offset_right = -16.0
	menu_bar.offset_bottom = 96.0
	menu_bar.alignment = BoxContainer.ALIGNMENT_END
	menu_bar.add_theme_constant_override("separation", 8)
	add_child(menu_bar)

	menu_bar.add_child(_make_menu_button("Info", _toggle_info_panel))
	menu_bar.add_child(_make_menu_button("View", _emit_view_requested))
	menu_bar.add_child(_make_menu_button("Rotate", _emit_camera_rotate_requested))

	var movement_panel := PanelContainer.new()
	movement_panel.anchor_left = 1.0
	movement_panel.anchor_top = 1.0
	movement_panel.anchor_right = 1.0
	movement_panel.anchor_bottom = 1.0
	movement_panel.offset_left = -260.0
	movement_panel.offset_top = -260.0
	movement_panel.offset_right = -20.0
	movement_panel.offset_bottom = -20.0
	movement_panel.modulate = Color(1.0, 1.0, 1.0, 0.9)
	add_child(movement_panel)

	var grid := GridContainer.new()
	grid.columns = 3
	movement_panel.add_child(grid)

	grid.add_child(_make_spacer())
	grid.add_child(_make_action_button("Up", _emit_move_forward_requested))
	grid.add_child(_make_spacer())
	grid.add_child(_make_action_button("Left", _emit_rotate_left_requested))
	grid.add_child(_make_view_button())
	grid.add_child(_make_action_button("Right", _emit_rotate_right_requested))
	grid.add_child(_make_spacer())
	grid.add_child(_make_action_button("Down", _emit_move_back_requested))
	grid.add_child(_make_spacer())

	info_panel = PanelContainer.new()
	info_panel.visible = false
	info_panel.anchor_left = 0.5
	info_panel.anchor_top = 0.5
	info_panel.anchor_right = 0.5
	info_panel.anchor_bottom = 0.5
	info_panel.offset_left = -150.0
	info_panel.offset_top = -170.0
	info_panel.offset_right = 150.0
	info_panel.offset_bottom = 170.0
	info_panel.modulate = Color(0.12, 0.12, 0.15, 0.96)
	add_child(info_panel)

	var info_margin := MarginContainer.new()
	info_margin.add_theme_constant_override("margin_left", 16)
	info_margin.add_theme_constant_override("margin_top", 16)
	info_margin.add_theme_constant_override("margin_right", 16)
	info_margin.add_theme_constant_override("margin_bottom", 16)
	info_panel.add_child(info_margin)

	var info_box := VBoxContainer.new()
	info_box.add_theme_constant_override("separation", 10)
	info_margin.add_child(info_box)

	var info_label := Label.new()
	info_label.text = "Controls\n\nSwipe or use arrows: move relative to facing\nView: cycle first/third/isometric\nRotate: rotate camera angle\nExit: quit the game"
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_box.add_child(info_label)

	var info_buttons := HBoxContainer.new()
	info_buttons.add_theme_constant_override("separation", 8)
	info_box.add_child(info_buttons)
	info_buttons.add_child(_make_menu_button("Close", _toggle_info_panel))
	info_buttons.add_child(_make_menu_button("Exit", _emit_exit_requested))


func _make_action_button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(72.0, 72.0)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(callback)
	return button


func _make_spacer() -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(72.0, 72.0)
	return spacer


func _make_center_pad() -> Control:
	var center := Control.new()
	center.custom_minimum_size = Vector2(72.0, 72.0)
	return center


func _make_menu_button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(72.0, 40.0)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(callback)
	return button


func _make_view_button() -> Button:
	var button := Button.new()
	button.text = "View"
	button.custom_minimum_size = Vector2(72.0, 72.0)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(_emit_view_requested)
	return button


func _emit_move_forward_requested() -> void:
	emit_signal("move_forward_requested")


func _emit_move_back_requested() -> void:
	emit_signal("move_back_requested")


func _emit_rotate_left_requested() -> void:
	emit_signal("rotate_left_requested")


func _emit_rotate_right_requested() -> void:
	emit_signal("rotate_right_requested")


func _emit_view_requested() -> void:
	emit_signal("view_requested")


func _emit_camera_rotate_requested() -> void:
	emit_signal("camera_rotate_requested")


func _emit_exit_requested() -> void:
	emit_signal("exit_requested")


func _toggle_info_panel() -> void:
	if info_panel:
		info_panel.visible = not info_panel.visible


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_V:
			emit_signal("view_requested")
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_C:
			emit_signal("camera_rotate_requested")
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_I:
			_toggle_info_panel()
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_ESCAPE:
			emit_signal("exit_requested")
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_UP or event.keycode == KEY_W:
			emit_signal("move_forward_requested")
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_DOWN or event.keycode == KEY_S or event.keycode == KEY_BACKSPACE:
			emit_signal("move_back_requested")
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_LEFT or event.keycode == KEY_A:
			emit_signal("rotate_left_requested")
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_RIGHT or event.keycode == KEY_D:
			emit_signal("rotate_right_requested")
			get_viewport().set_input_as_handled()
			return

	if event is InputEventScreenTouch:
		if event.pressed:
			swipe_active = true
			swipe_start = event.position
		else:
			if swipe_active:
				_emit_swipe(event.position)
			swipe_active = false
		get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			swipe_active = true
			swipe_start = event.position
		else:
			if swipe_active:
				_emit_swipe(event.position)
			swipe_active = false


func _emit_swipe(end_position: Vector2) -> void:
	var delta := end_position - swipe_start
	if delta.length() < SWIPE_THRESHOLD:
		return
	if abs(delta.x) > abs(delta.y):
		emit_signal("move_requested", Vector2i(1, 0) if delta.x > 0.0 else Vector2i(-1, 0))
	else:
		emit_signal("move_requested", Vector2i(0, 1) if delta.y > 0.0 else Vector2i(0, -1))