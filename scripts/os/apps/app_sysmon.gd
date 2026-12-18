extends OSApp
## Monitor Sistem: grafik CPU dan RAM, penggunaan disk, waktu aktif.


class Graph extends Control:
	var values: Array[float] = []
	var line_color := Color(0.3, 0.8, 1.0)
	var caption := ""

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(0.05, 0.07, 0.1))
		for i in range(1, 4):
			var y := size.y * i / 4.0
			draw_line(Vector2(0, y), Vector2(size.x, y), Color(1, 1, 1, 0.08), 1.0)
		if values.size() >= 2:
			var pts := PackedVector2Array()
			for i in values.size():
				var x := size.x * float(i) / float(PCState.HISTORY_LEN - 1)
				var y := size.y * (1.0 - clampf(values[i], 0.0, 100.0) / 100.0)
				pts.append(Vector2(x, y))
			draw_polyline(pts, line_color, 2.5, true)
		draw_rect(r, Color(1, 1, 1, 0.25), false, 1.5)
		draw_string(ThemeDB.fallback_font, Vector2(8, 22), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)


var _cpu_graph: Graph
var _ram_graph: Graph
var _info: Label


func _init() -> void:
	app_title = "Monitor Sistem"
	default_size = Vector2(620, 440)


func _build() -> void:
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	_cpu_graph = Graph.new()
	_cpu_graph.line_color = Color(0.3, 0.8, 1.0)
	_cpu_graph.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cpu_graph.custom_minimum_size = Vector2(0, 110)
	box.add_child(_cpu_graph)
	_ram_graph = Graph.new()
	_ram_graph.line_color = Color(0.5, 1.0, 0.6)
	_ram_graph.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_ram_graph.custom_minimum_size = Vector2(0, 110)
	box.add_child(_ram_graph)
	_info = Label.new()
	_info.add_theme_font_size_override("font_size", 20)
	box.add_child(_info)
	on_tick()


func on_tick() -> void:
	_cpu_graph.values = pc.history_cpu
	_ram_graph.values = pc.history_ram
	_cpu_graph.caption = "CPU  %.0f%%   suhu %.0f C" % [pc.cpu_usage, pc.cpu_temp]
	_ram_graph.caption = "RAM  %.1f / %.1f GB" % [pc.ram_used_mb / 1024.0, pc.ram_total_mb() / 1024.0]
	var s := int(pc.uptime_seconds())
	_info.text = "Disk: %.1f / %.0f GB     Waktu aktif: %02d:%02d:%02d     Proses: %d" % [
			pc.disk_used_gb(), pc.disk_total_gb(), s / 3600, (s % 3600) / 60, s % 60, pc.processes.size()]
	_cpu_graph.queue_redraw()
	_ram_graph.queue_redraw()
