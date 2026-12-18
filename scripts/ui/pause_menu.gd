class_name PauseMenu
extends CanvasLayer
## Menu jeda: lanjut, kualitas grafis, majukan waktu, simpan, keluar (non-iOS).

signal resume_requested
signal save_requested
signal advance_time_requested

var _quality_buttons: Array[Button] = []
var _status: Label


func _init() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


func _ready() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.65)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	panel.add_child(margin)

	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(520.0, 0.0)
	box.add_theme_constant_override("separation", 12)
	margin.add_child(box)

	var title := _label("Jeda", 38)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	box.add_child(_button("Lanjutkan", func() -> void: resume_requested.emit()))
	box.add_child(_label("Kualitas Grafis", 22))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var group := ButtonGroup.new()
	for i in Settings.QUALITY_NAMES.size():
		var b := _button(Settings.QUALITY_NAMES[i], Callable())
		b.toggle_mode = true
		b.button_group = group
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void: Settings.apply_quality(i))
		row.add_child(b)
		_quality_buttons.append(b)
	box.add_child(row)

	box.add_child(_button("Majukan waktu +3 jam", func() -> void: advance_time_requested.emit()))
	box.add_child(_button("Simpan game", func() -> void: save_requested.emit()))
	if not OS.has_feature("ios") and not OS.has_feature("web"):
		box.add_child(_button("Keluar", func() -> void: get_tree().quit()))
	_status = _label("", 18)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_status)


func open() -> void:
	for i in _quality_buttons.size():
		_quality_buttons[i].set_pressed_no_signal(i == Settings.quality)
	_status.text = ""
	visible = true


func close() -> void:
	visible = false


func set_status(text: String) -> void:
	_status.text = text


func _label(text: String, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	return l


func _button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0.0, 60.0)
	b.add_theme_font_size_override("font_size", 24)
	b.focus_mode = Control.FOCUS_NONE
	if on_press.is_valid():
		b.pressed.connect(on_press)
	return b
