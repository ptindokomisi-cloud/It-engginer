class_name Desktop
extends CanvasLayer
## Desktop ITOS: layar di dalam bezel monitor, ikon, jendela, taskbar, menu Mulai,
## urutan boot dan shutdown. Disentuh lewat emulasi mouse dari sentuhan layar.

signal exit_requested

const APP_ORDER: Array[String] = ["files", "terminal", "browser", "editor", "sysmon", "taskman", "hwmon"]

const APPS := {
	"files": {"title": "Berkas", "icon": "B", "color": Color(0.93, 0.68, 0.2),
			"script": preload("res://scripts/os/apps/app_files.gd"), "cpu": 0.8, "mem": 90.0},
	"terminal": {"title": "Terminal", "icon": ">_", "color": Color(0.2, 0.7, 0.45),
			"script": preload("res://scripts/os/apps/app_terminal.gd"), "cpu": 0.8, "mem": 60.0},
	"browser": {"title": "Browser", "icon": "W", "color": Color(0.25, 0.55, 0.95),
			"script": preload("res://scripts/os/apps/app_browser.gd"), "cpu": 6.0, "mem": 240.0},
	"editor": {"title": "Editor Teks", "icon": "Aa", "color": Color(0.7, 0.45, 0.9),
			"script": preload("res://scripts/os/apps/app_editor.gd"), "cpu": 0.4, "mem": 45.0},
	"sysmon": {"title": "Monitor Sistem", "icon": "M", "color": Color(0.2, 0.75, 0.85),
			"script": preload("res://scripts/os/apps/app_sysmon.gd"), "cpu": 2.0, "mem": 70.0},
	"taskman": {"title": "Task Manager", "icon": "T", "color": Color(0.9, 0.4, 0.35),
			"script": preload("res://scripts/os/apps/app_taskman.gd"), "cpu": 1.5, "mem": 55.0},
	"hwmon": {"title": "Perangkat Keras", "icon": "H", "color": Color(0.85, 0.55, 0.25),
			"script": preload("res://scripts/os/apps/app_hwmon.gd"), "cpu": 1.0, "mem": 50.0},
}

var pc: PCState
var clock_provider := Callable()
## Pengali kecepatan boot/shutdown (dipakai tes agar cepat).
var boot_speed := 1.0

var _root: Control
var _margin: MarginContainer
var _window_layer: Control
var _taskbar: PanelContainer
var _taskbar_buttons: HBoxContainer
var _clock: Label
var _start_menu: PanelContainer
var _start_button: Button
var _boot_overlay: ColorRect
var _boot_label: Label
var _windows: Array[OSWindow] = []
var _focused: OSWindow = null
var _tick_timer: Timer
var _booting := false
var _active := false


func _init() -> void:
	layer = 15
	visible = false


func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)

	_margin = MarginContainer.new()
	_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_margin)
	var bezel := PanelContainer.new()
	var bs := StyleBoxFlat.new()
	bs.bg_color = Color(0.02, 0.02, 0.03)
	bs.border_color = Color(0.12, 0.12, 0.15)
	bs.set_border_width_all(6)
	bs.set_corner_radius_all(18)
	bs.set_content_margin_all(6)
	bezel.add_theme_stylebox_override("panel", bs)
	_margin.add_child(bezel)

	var screen := Control.new()
	screen.clip_contents = true
	screen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	screen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bezel.add_child(screen)
	_build_screen(screen)

	_tick_timer = Timer.new()
	_tick_timer.wait_time = 0.5
	_tick_timer.timeout.connect(_on_tick)
	add_child(_tick_timer)

	get_viewport().size_changed.connect(_layout)
	_layout()


func _build_screen(screen: Control) -> void:
	# Wallpaper
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(0.04, 0.1, 0.22), Color(0.05, 0.38, 0.45)])
	grad.offsets = PackedFloat32Array([0.0, 1.0])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(1, 1)
	tex.width = 256
	tex.height = 256
	var wall := TextureRect.new()
	wall.texture = tex
	wall.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wall.stretch_mode = TextureRect.STRETCH_SCALE
	wall.set_anchors_preset(Control.PRESET_FULL_RECT)
	wall.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(wall)

	var mark := Label.new()
	mark.text = "ITOS 1.0"
	mark.modulate = Color(1, 1, 1, 0.25)
	mark.add_theme_font_size_override("font_size", 40)
	mark.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	mark.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	mark.grow_vertical = Control.GROW_DIRECTION_BEGIN
	mark.offset_right = -20.0
	mark.offset_bottom = -70.0
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(mark)

	# Ikon desktop (2 kolom)
	var icons := GridContainer.new()
	icons.columns = 2
	icons.position = Vector2(14, 14)
	icons.add_theme_constant_override("h_separation", 8)
	icons.add_theme_constant_override("v_separation", 8)
	screen.add_child(icons)
	for id in APP_ORDER:
		icons.add_child(_icon_button(id))

	# Lapisan jendela
	_window_layer = Control.new()
	_window_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_window_layer.offset_bottom = -56.0
	_window_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(_window_layer)

	# Taskbar
	_taskbar = PanelContainer.new()
	_taskbar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_taskbar.offset_top = -56.0
	var ts := StyleBoxFlat.new()
	ts.bg_color = Color(0.06, 0.07, 0.1, 0.96)
	ts.set_content_margin_all(6)
	_taskbar.add_theme_stylebox_override("panel", ts)
	screen.add_child(_taskbar)
	var tb := HBoxContainer.new()
	tb.add_theme_constant_override("separation", 6)
	_taskbar.add_child(tb)
	_start_button = Button.new()
	_start_button.text = "Mulai"
	_start_button.custom_minimum_size = Vector2(110, 44)
	_start_button.add_theme_font_size_override("font_size", 20)
	_start_button.focus_mode = Control.FOCUS_NONE
	_start_button.pressed.connect(func() -> void: _start_menu.visible = not _start_menu.visible)
	tb.add_child(_start_button)
	_taskbar_buttons = HBoxContainer.new()
	_taskbar_buttons.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_taskbar_buttons.add_theme_constant_override("separation", 4)
	tb.add_child(_taskbar_buttons)
	_clock = Label.new()
	_clock.add_theme_font_size_override("font_size", 20)
	_clock.custom_minimum_size = Vector2(190, 0)
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_clock.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tb.add_child(_clock)

	# Menu Mulai
	_start_menu = PanelContainer.new()
	_start_menu.visible = false
	_start_menu.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_start_menu.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_start_menu.offset_left = 6.0
	_start_menu.offset_bottom = -62.0
	var ms := StyleBoxFlat.new()
	ms.bg_color = Color(0.08, 0.1, 0.14, 0.98)
	ms.border_color = Color(0.25, 0.65, 0.9)
	ms.set_border_width_all(2)
	ms.set_corner_radius_all(10)
	ms.set_content_margin_all(8)
	_start_menu.add_theme_stylebox_override("panel", ms)
	screen.add_child(_start_menu)
	var mv := VBoxContainer.new()
	mv.custom_minimum_size = Vector2(300, 0)
	mv.add_theme_constant_override("separation", 4)
	_start_menu.add_child(mv)
	for id in APP_ORDER:
		mv.add_child(_menu_button(str(APPS[id]["title"]), func() -> void: open_app(id)))
	mv.add_child(HSeparator.new())
	mv.add_child(_menu_button("Berdiri dari meja", close_session))
	mv.add_child(_menu_button("Mulai ulang", func() -> void: request_power("restart")))
	mv.add_child(_menu_button("Matikan", func() -> void: request_power("off")))

	# Layar boot
	_boot_overlay = ColorRect.new()
	_boot_overlay.color = Color.BLACK
	_boot_overlay.visible = false
	_boot_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_boot_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_boot_overlay.gui_input.connect(_on_boot_input)
	screen.add_child(_boot_overlay)
	_boot_label = Label.new()
	_boot_label.position = Vector2(24, 20)
	_boot_label.add_theme_font_size_override("font_size", 20)
	_boot_label.add_theme_color_override("font_color", Color(0.45, 0.95, 0.6))
	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["Menlo", "Consolas", "DejaVu Sans Mono", "monospace"])
	_boot_label.add_theme_font_override("font", mono)
	_boot_overlay.add_child(_boot_label)


func _icon_button(id: String) -> Button:
	var info: Dictionary = APPS[id]
	var b := Button.new()
	b.text = "%s\n%s" % [info["icon"], info["title"]]
	b.custom_minimum_size = Vector2(96, 96)
	b.add_theme_font_size_override("font_size", 16)
	b.focus_mode = Control.FOCUS_NONE
	var col: Color = info["color"]
	for state in ["normal", "hover", "pressed", "focus"]:
		var s := StyleBoxFlat.new()
		s.bg_color = col.darkened(0.45) if state == "normal" else col.darkened(0.15)
		s.set_corner_radius_all(12)
		s.border_color = col
		s.set_border_width_all(2)
		b.add_theme_stylebox_override(state, s)
	b.pressed.connect(func() -> void: open_app(id))
	return b


func _menu_button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, 46)
	b.add_theme_font_size_override("font_size", 20)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func() -> void:
		_start_menu.visible = false
		cb.call())
	return b


func _layout() -> void:
	if _margin == null:
		return
	var safe := UiUtil.safe_rect(get_viewport())
	var vp := get_viewport().get_visible_rect().size
	_margin.add_theme_constant_override("margin_left", int(safe.position.x) + 16)
	_margin.add_theme_constant_override("margin_right", int(vp.x - safe.end.x) + 16)
	_margin.add_theme_constant_override("margin_top", int(safe.position.y) + 10)
	_margin.add_theme_constant_override("margin_bottom", int(vp.y - safe.end.y) + 10)


# --- Sesi ---------------------------------------------------------------

func open_session(p_pc: PCState) -> void:
	pc = p_pc
	_active = true
	visible = true
	_tick_timer.start()
	_refresh_clock()
	if pc.powered:
		_boot_overlay.visible = false
	else:
		_boot()


func close_session() -> void:
	if not _active:
		return
	_active = false
	_booting = false
	visible = false
	_start_menu.visible = false
	_tick_timer.stop()
	exit_requested.emit()


func is_session_ready() -> bool:
	return _active and pc != null and pc.powered and not _booting


func request_power(mode: String) -> void:
	if mode == "restart":
		_restart()
	else:
		_shutdown()


func _boot() -> void:
	_booting = true
	_boot_overlay.visible = true
	_boot_label.text = ""
	var lines := [
		"ITBIOS v1.0",
		"CPU  : %s  %d core @ %.1f GHz" % [pc.cpu["model"], pc.cpu["cores"], pc.cpu["ghz"]],
		"RAM  : %d MB ... OK" % int(pc.ram_total_mb()),
		"GPU  : %s" % pc.gpu["model"],
		"Disk : %s ... OK" % pc.storage[0]["model"],
		"",
		"Memuat ITOS 1.0 ...",
		"Layanan sistem dimulai.",
		"Selamat datang, engineer.",
	]
	for line in lines:
		if not _booting:
			break
		_boot_label.text += line + "\n"
		await get_tree().create_timer(0.32 / boot_speed).timeout
		if not _active:
			_booting = false
			return
	pc.power_on()
	_booting = false
	_boot_overlay.visible = false


func _on_boot_input(event: InputEvent) -> void:
	if _booting and event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		_booting = false # ketuk untuk melewati urutan boot


func _shutdown() -> void:
	await _power_down()
	close_session()


func _restart() -> void:
	await _power_down()
	if _active:
		_boot()


func _power_down() -> void:
	_start_menu.visible = false
	close_all_windows()
	_boot_overlay.visible = true
	_boot_label.text = "Mematikan sistem...\n"
	pc.power_off()
	await get_tree().create_timer(0.9 / boot_speed).timeout
	_boot_overlay.visible = false


# --- Jendela ------------------------------------------------------------

func open_app(id: String, args := {}) -> OSWindow:
	if pc == null or not pc.powered or _booting or not APPS.has(id):
		return null
	var info: Dictionary = APPS[id]
	var app: OSApp = (info["script"] as GDScript).new()
	var win := OSWindow.new()
	_window_layer.add_child(win)
	win.pid = pc.spawn(str(info["title"]), float(info["cpu"]), float(info["mem"]), "app")
	win.setup(app, pc, self, id)
	app.open_args(args)

	var area := _window_layer.size
	var want := app.default_size
	if area.x > 0.0 and area.y > 0.0:
		want = Vector2(minf(want.x, area.x - 40.0), minf(want.y, area.y - 20.0))
	win.size = want
	win.position = Vector2(300.0, 14.0) + Vector2(36.0, 32.0) * float(_windows.size() % 5)
	win.closed.connect(_close_window)
	win.minimize_requested.connect(_minimize_window)
	_windows.append(win)
	_add_taskbar_button(win)
	focus_window(win)
	_start_menu.visible = false
	return win


func window_count() -> int:
	return _windows.size()


func get_app(id: String) -> OSApp:
	for w in _windows:
		if w.app_id == id:
			return w.app
	return null


func close_all_windows() -> void:
	for w in _windows.duplicate():
		_close_window(w)


func close_window_for(app: OSApp) -> void:
	for w in _windows:
		if w.app == app:
			_close_window(w)
			return


## Hentikan proses. Mengembalikan "" jika berhasil, atau pesan galat.
func kill_process(pid: int) -> String:
	for w in _windows:
		if w.pid == pid:
			_close_window(w)
			return ""
	for p in pc.processes:
		if p["pid"] == pid:
			return "proses sistem tidak dapat dihentikan"
	return "proses %d tidak ditemukan" % pid


func focus_window(win: OSWindow) -> void:
	win.minimized = false
	win.visible = true
	_window_layer.move_child(win, -1)
	_focused = win
	for w in _windows:
		w.set_active(w == win)
	_refresh_taskbar()


func _minimize_window(win: OSWindow) -> void:
	win.minimized = true
	win.visible = false
	if _focused == win:
		_focused = null
		for i in range(_window_layer.get_child_count() - 1, -1, -1):
			var w := _window_layer.get_child(i) as OSWindow
			if w != null and w.visible:
				focus_window(w)
				return
	_refresh_taskbar()


func _close_window(win: OSWindow) -> void:
	if not _windows.has(win):
		return
	win.app.on_close()
	pc.kill(win.pid)
	_windows.erase(win)
	if win.taskbar_button != null:
		win.taskbar_button.queue_free()
	if _focused == win:
		_focused = null
	win.queue_free()
	if _focused == null and not _windows.is_empty():
		focus_window(_windows.back())
	else:
		_refresh_taskbar()


func _add_taskbar_button(win: OSWindow) -> void:
	var b := Button.new()
	b.text = win.app.app_title
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(130, 44)
	b.clip_text = true
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func() -> void:
		if win.minimized or win != _focused:
			focus_window(win)
		else:
			_minimize_window(win))
	_taskbar_buttons.add_child(b)
	win.taskbar_button = b


func _refresh_taskbar() -> void:
	for w in _windows:
		if w.taskbar_button != null:
			w.taskbar_button.set_pressed_no_signal(w == _focused and not w.minimized)


func _input(event: InputEvent) -> void:
	if not _active:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed \
			and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var pos := (event as InputEventMouseButton).position
		if _start_menu.visible and not _start_menu.get_global_rect().has_point(pos) \
				and not _start_button.get_global_rect().has_point(pos):
			_start_menu.visible = false
		for i in range(_window_layer.get_child_count() - 1, -1, -1):
			var w := _window_layer.get_child(i) as OSWindow
			if w != null and w.visible and w.get_global_rect().has_point(pos):
				if w != _focused:
					focus_window(w)
				break


func _on_tick() -> void:
	if pc == null:
		return
	pc.tick(0.5)
	_refresh_clock()
	for w in _windows:
		if w.visible:
			w.app.on_tick()


func _refresh_clock() -> void:
	if clock_provider.is_valid():
		_clock.text = str(clock_provider.call())
