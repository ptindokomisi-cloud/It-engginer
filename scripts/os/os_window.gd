class_name OSWindow
extends PanelContainer
## Jendela ITOS: bar judul yang bisa diseret, minimize, maximize, tutup.

signal closed(win: OSWindow)
signal minimize_requested(win: OSWindow)

var app: OSApp
var app_id := ""
var pid := -1
var minimized := false
var taskbar_button: Button

var _title_bar: PanelContainer
var _dragging := false
var _drag_offset := Vector2.ZERO
var _maximized := false
var _restore_rect := Rect2()
var _style_active: StyleBoxFlat
var _style_inactive: StyleBoxFlat
var _bar_active: StyleBoxFlat
var _bar_inactive: StyleBoxFlat


func setup(p_app: OSApp, p_pc: PCState, p_desktop: Node, id: String) -> void:
	app = p_app
	app_id = id
	custom_minimum_size = Vector2(340.0, 220.0)
	_style_active = _panel_style(Color(0.09, 0.11, 0.15), Color(0.25, 0.65, 0.9), 12)
	_style_inactive = _panel_style(Color(0.09, 0.11, 0.15), Color(0.25, 0.28, 0.35), 12)
	_bar_active = _panel_style(Color(0.14, 0.3, 0.45), Color(0, 0, 0, 0), 8)
	_bar_inactive = _panel_style(Color(0.15, 0.17, 0.22), Color(0, 0, 0, 0), 8)
	add_theme_stylebox_override("panel", _style_inactive)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	add_child(box)

	_title_bar = PanelContainer.new()
	_title_bar.add_theme_stylebox_override("panel", _bar_inactive)
	box.add_child(_title_bar)
	var bar := HBoxContainer.new()
	_title_bar.add_child(bar)
	var title := Label.new()
	title.text = "  " + app.app_title
	title.add_theme_font_size_override("font_size", 20)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(title)
	bar.add_child(_bar_button("_", func() -> void: minimize_requested.emit(self)))
	bar.add_child(_bar_button("[]", toggle_maximize))
	bar.add_child(_bar_button("X", func() -> void: closed.emit(self)))
	_title_bar.gui_input.connect(_on_title_input)

	app.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	app.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(app)
	app.setup(p_pc, p_desktop)


func set_active(on: bool) -> void:
	add_theme_stylebox_override("panel", _style_active if on else _style_inactive)
	_title_bar.add_theme_stylebox_override("panel", _bar_active if on else _bar_inactive)


func toggle_maximize() -> void:
	var parent_ctrl := get_parent() as Control
	if parent_ctrl == null:
		return
	if _maximized:
		position = _restore_rect.position
		size = _restore_rect.size
	else:
		_restore_rect = Rect2(position, size)
		position = Vector2.ZERO
		size = parent_ctrl.size
	_maximized = not _maximized
	_dragging = false


func _on_title_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mb := event as InputEventMouseButton
		if mb.pressed:
			if mb.double_click:
				toggle_maximize()
				return
			_dragging = not _maximized
			_drag_offset = get_global_mouse_position() - global_position
		else:
			_dragging = false
	elif event is InputEventMouseMotion and _dragging:
		var parent_ctrl := get_parent() as Control
		if parent_ctrl == null:
			return
		var target := get_global_mouse_position() - _drag_offset - parent_ctrl.global_position
		position = target.clamp(Vector2(-size.x + 120.0, 0.0), parent_ctrl.size - Vector2(120.0, 44.0))


func _bar_button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(52.0, 40.0)
	b.add_theme_font_size_override("font_size", 18)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(on_press)
	return b


func _panel_style(bg: Color, border: Color, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2 if border.a > 0.0 else 0)
	s.set_corner_radius_all(radius)
	return s
