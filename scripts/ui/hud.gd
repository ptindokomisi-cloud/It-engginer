class_name Hud
extends CanvasLayer
## HUD: jam game, FPS, prompt interaksi, dan crosshair.

var root: Control

var _time_label: Label
var _fps_label: Label
var _prompt_panel: PanelContainer
var _prompt_label: Label
var _crosshair: ColorRect


func _init() -> void:
	layer = 5


func _ready() -> void:
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_time_label = _make_label(28)
	root.add_child(_time_label)
	_fps_label = _make_label(18)
	_fps_label.modulate = Color(1, 1, 1, 0.6)
	root.add_child(_fps_label)

	_crosshair = ColorRect.new()
	_crosshair.color = Color(1, 1, 1, 0.75)
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crosshair.set_anchors_preset(Control.PRESET_CENTER)
	_crosshair.offset_left = -3.0
	_crosshair.offset_right = 3.0
	_crosshair.offset_top = -3.0
	_crosshair.offset_bottom = 3.0
	root.add_child(_crosshair)

	_prompt_panel = PanelContainer.new()
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.06, 0.1, 0.72)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(14)
	_prompt_panel.add_theme_stylebox_override("panel", style)
	_prompt_label = _make_label(30)
	_prompt_panel.add_child(_prompt_label)
	root.add_child(_prompt_panel)
	_prompt_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN

	get_viewport().size_changed.connect(_layout)
	_layout()


func _layout() -> void:
	var safe := UiUtil.safe_rect(get_viewport())
	_time_label.position = safe.position + Vector2(24.0, 16.0)
	_fps_label.position = safe.position + Vector2(24.0, 54.0)
	var bottom_gap := get_viewport().get_visible_rect().size.y - safe.end.y
	_prompt_panel.offset_bottom = -(bottom_gap + 230.0)
	_prompt_panel.offset_top = _prompt_panel.offset_bottom


func set_clock(day: int, time_text: String) -> void:
	_time_label.text = "Hari %d  %s" % [day, time_text]
	_fps_label.text = "%d FPS" % Engine.get_frames_per_second()


func set_prompt(text: String) -> void:
	_prompt_label.text = text
	_prompt_panel.visible = text != ""


func set_crosshair_visible(value: bool) -> void:
	_crosshair.visible = value


func _make_label(font_size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
