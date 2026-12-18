extends OSApp
## Task Manager: daftar proses nyata PC; aplikasi dapat dihentikan.

var _tree: Tree
var _status: Label
var _items: Dictionary = {} # pid -> TreeItem


func _init() -> void:
	app_title = "Task Manager"
	default_size = Vector2(620, 420)


func _build() -> void:
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.add_theme_constant_override("separation", 6)
	add_child(box)

	_tree = Tree.new()
	_tree.columns = 5
	_tree.column_titles_visible = true
	_tree.hide_root = true
	_tree.select_mode = Tree.SELECT_ROW
	_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tree.add_theme_font_size_override("font_size", 18)
	var titles := ["PID", "Nama", "CPU %", "Mem MB", "Tipe"]
	for i in titles.size():
		_tree.set_column_title(i, titles[i])
	_tree.set_column_expand(1, true)
	_tree.set_column_custom_minimum_width(0, 70)
	_tree.set_column_custom_minimum_width(2, 80)
	_tree.set_column_custom_minimum_width(3, 90)
	_tree.set_column_custom_minimum_width(4, 90)
	_tree.create_item()
	box.add_child(_tree)

	var row := HBoxContainer.new()
	var end_btn := Button.new()
	end_btn.text = "Akhiri Proses"
	end_btn.custom_minimum_size = Vector2(160, 44)
	end_btn.focus_mode = Control.FOCUS_NONE
	end_btn.pressed.connect(_end_selected)
	row.add_child(end_btn)
	_status = Label.new()
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.add_theme_font_size_override("font_size", 16)
	row.add_child(_status)
	box.add_child(row)
	_refresh()


func on_tick() -> void:
	_refresh()


func _refresh() -> void:
	var seen := {}
	for p in pc.processes:
		var pid: int = p["pid"]
		seen[pid] = true
		var item: TreeItem = _items.get(pid)
		if item == null:
			item = _tree.create_item(_tree.get_root())
			_items[pid] = item
			item.set_metadata(0, pid)
		item.set_text(0, str(pid))
		item.set_text(1, str(p["name"]))
		item.set_text(2, "%.1f" % float(p["cpu"]))
		item.set_text(3, str(int(p["mem_mb"])))
		item.set_text(4, "sistem" if p["kind"] == "system" else "aplikasi")
	for pid in _items.keys():
		if not seen.has(pid):
			(_items[pid] as TreeItem).free()
			_items.erase(pid)


func _end_selected() -> void:
	var item := _tree.get_selected()
	if item == null:
		_status.text = "Pilih proses dulu."
		return
	var pid: int = item.get_metadata(0)
	var err: String = desktop.kill_process(pid)
	_status.text = ("Ditolak: " + err) if err != "" else "Proses %d dihentikan." % pid
