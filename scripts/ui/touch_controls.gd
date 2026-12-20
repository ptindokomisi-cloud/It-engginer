class_name TouchControls
extends Control
## Kontrol sentuh multitouch: joystick melayang (kiri), geser untuk melihat (kanan),
## serta tombol AKSI / KAMERA / MENU. Semua disentuh lewat event layar mentah
## sehingga joystick dan tombol bisa dipakai bersamaan.

signal look(delta: Vector2)
signal interact_pressed
signal view_pressed
signal menu_pressed

const JOY_RADIUS := 95.0
const JOY_DEADZONE := 0.12
const LOOK_SENSITIVITY := 0.0042

var move_vector := Vector2.ZERO
var interact_ready := false:
	set(value):
		if value != interact_ready:
			interact_ready = value
			queue_redraw()

var _joy_index := -1
var _joy_origin := Vector2.ZERO
var _joy_pos := Vector2.ZERO
var _look_index := -1
var _buttons: Dictionary = {} # id -> {center, radius, label}
var _held: Dictionary = {}    # indeks sentuhan -> id tombol
var _joy_hint := Vector2(170.0, 540.0)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(_layout)
	_layout()


func _layout() -> void:
	var safe := UiUtil.safe_rect(get_viewport())
	var right := safe.end.x
	var bottom := safe.end.y
	_buttons = {
		"interact": {"center": Vector2(right - 150.0, bottom - 150.0), "radius": 70.0, "label": "AKSI"},
		"view": {"center": Vector2(right - 150.0, bottom - 310.0), "radius": 46.0, "label": "KAMERA"},
		"menu": {"center": Vector2(right - 56.0, safe.position.y + 56.0), "radius": 32.0, "label": "MENU"},
	}
	_joy_hint = Vector2(safe.position.x + 170.0, bottom - 170.0)
	queue_redraw()


func release_all() -> void:
	_joy_index = -1
	_look_index = -1
	_held.clear()
	move_vector = Vector2.ZERO
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var t := make_input_local(event) as InputEventScreenTouch
		if t.pressed:
			_touch_down(t.index, t.position)
		else:
			_touch_up(t.index)
	elif event is InputEventScreenDrag:
		var d := make_input_local(event) as InputEventScreenDrag
		_touch_drag(d.index, d.position, d.relative)


func _touch_down(index: int, pos: Vector2) -> void:
	for id in _buttons:
		var b: Dictionary = _buttons[id]
		if pos.distance_to(b["center"]) <= float(b["radius"]) * 1.2:
			_held[index] = id
			queue_redraw()
			match id:
				"interact": interact_pressed.emit()
				"view": view_pressed.emit()
				"menu": menu_pressed.emit()
			return
	var split_x := get_viewport().get_visible_rect().size.x * 0.45
	if _joy_index == -1 and pos.x < split_x:
		_joy_index = index
		_joy_origin = pos
		_joy_pos = pos
		move_vector = Vector2.ZERO
		queue_redraw()
	elif _look_index == -1:
		_look_index = index


func _touch_drag(index: int, pos: Vector2, rel: Vector2) -> void:
	if index == _joy_index:
		_joy_pos = pos
		var off := pos - _joy_origin
		var amount := minf(off.length() / JOY_RADIUS, 1.0)
		if amount < JOY_DEADZONE:
			move_vector = Vector2.ZERO
		else:
			move_vector = off.normalized() * ((amount - JOY_DEADZONE) / (1.0 - JOY_DEADZONE))
		queue_redraw()
	elif index == _look_index:
		look.emit(rel * LOOK_SENSITIVITY)


func _touch_up(index: int) -> void:
	if index == _joy_index:
		_joy_index = -1
		move_vector = Vector2.ZERO
	if index == _look_index:
		_look_index = -1
	_held.erase(index)
	queue_redraw()


func _draw() -> void:
	var line := Color(1, 1, 1, 0.35)
	if _joy_index >= 0:
		draw_circle(_joy_origin, JOY_RADIUS, Color(1, 1, 1, 0.10))
		draw_arc(_joy_origin, JOY_RADIUS, 0.0, TAU, 48, line, 3.0, true)
		var off := (_joy_pos - _joy_origin).limit_length(JOY_RADIUS)
		draw_circle(_joy_origin + off, 38.0, Color(1, 1, 1, 0.45))
	else:
		draw_arc(_joy_hint, JOY_RADIUS, 0.0, TAU, 48, Color(1, 1, 1, 0.18), 2.0, true)
		draw_circle(_joy_hint, 34.0, Color(1, 1, 1, 0.10))
	var font := ThemeDB.fallback_font
	for id in _buttons:
		var b: Dictionary = _buttons[id]
		var center: Vector2 = b["center"]
		var radius: float = b["radius"]
		var pressed := _held.values().has(id)
		var fill := Color(0, 0, 0, 0.35)
		var edge := line
		if id == "interact" and interact_ready:
			fill = Color(0.1, 0.55, 0.35, 0.65)
			edge = Color(0.5, 1.0, 0.75, 0.9)
		if pressed:
			fill = fill.lightened(0.35)
		draw_circle(center, radius, fill)
		draw_arc(center, radius, 0.0, TAU, 40, edge, 3.0, true)
		var label: String = b["label"]
		var fs := 22 if id == "interact" else 14
		var tw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, center + Vector2(-tw * 0.5, fs * 0.35), label,
				HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
