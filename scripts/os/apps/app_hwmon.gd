extends OSApp
## Monitor Perangkat Keras: spesifikasi komponen, beban, suhu, kipas, daya.

var _values: Dictionary = {}


func _init() -> void:
	app_title = "Monitor Perangkat Keras"
	default_size = Vector2(600, 420)


func _build() -> void:
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)
	for key in ["Prosesor", "Beban CPU", "Suhu CPU", "Memori (RAM)", "Kartu Grafis", "Penyimpanan",
			"Catu Daya", "Perkiraan Daya", "Kipas CPU", "Sistem Operasi"]:
		var k := Label.new()
		k.text = key
		k.add_theme_font_size_override("font_size", 20)
		k.modulate = Color(0.6, 0.85, 1.0)
		grid.add_child(k)
		var v := Label.new()
		v.add_theme_font_size_override("font_size", 20)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		grid.add_child(v)
		_values[key] = v
	on_tick()


func on_tick() -> void:
	var storage_text := ""
	for s in pc.storage:
		storage_text += "%s  " % s["model"]
	_put("Prosesor", "%s  (%d core @ %.1f GHz)" % [pc.cpu["model"], pc.cpu["cores"], pc.cpu["ghz"]])
	_put("Beban CPU", "%.0f %%" % pc.cpu_usage)
	_put("Suhu CPU", "%.0f C" % pc.cpu_temp)
	_put("Memori (RAM)", "%d GB  (terpakai %.1f GB)" % [pc.ram_gb, pc.ram_used_mb / 1024.0])
	_put("Kartu Grafis", "%s  (VRAM %d GB)" % [pc.gpu["model"], pc.gpu["vram_gb"]])
	_put("Penyimpanan", "%s(%.1f / %.0f GB)" % [storage_text, pc.disk_used_gb(), pc.disk_total_gb()])
	_put("Catu Daya", "%d W" % pc.psu_watts)
	_put("Perkiraan Daya", "%.0f W" % (45.0 + pc.cpu_usage * 0.8))
	_put("Kipas CPU", "%d RPM" % int(800.0 + pc.cpu_temp * 20.0))
	_put("Sistem Operasi", pc.os_name)


func _put(key: String, text: String) -> void:
	(_values[key] as Label).text = text
