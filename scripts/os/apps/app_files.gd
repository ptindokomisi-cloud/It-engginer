extends OSApp
## Berkas: jelajah, buka, buat, dan hapus berkas pada sistem berkas virtual.

var path := VirtualFS.HOME

var _list: ItemList
var _path_label: Label
var _status: Label
var _name_row: HBoxContainer
var _name_edit: LineEdit
var _delete_btn: Button
var _pending := ""          # "dir" atau "file" saat menamai item baru
var _confirm_token := 0
var _confirming := false
var _signature := ""
var _entries: Array[Dictionary] = []


func _init() -> void:
	app_title = "Berkas"
	default_size = Vector2(640, 440)


func _build() -> void:
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.add_theme_constant_override("separation", 6)
	add_child(box)

	var top := HBoxContainer.new()
	top.add_child(_btn("Naik", _go_up))
	top.add_child(_btn("Beranda", func() -> void: _navigate(VirtualFS.HOME)))
	_path_label = Label.new()
	_path_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_path_label.clip_text = true
	_path_label.add_theme_font_size_override("font_size", 18)
	top.add_child(_path_label)
	box.add_child(top)

	_list = ItemList.new()
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.add_theme_font_size_override("font_size", 20)
	_list.item_activated.connect(func(_i: int) -> void: _open_selected())
	box.add_child(_list)

	var actions := HBoxContainer.new()
	actions.add_child(_btn("Buka", _open_selected))
	actions.add_child(_btn("Folder Baru", func() -> void: _ask_name("dir")))
	actions.add_child(_btn("File Baru", func() -> void: _ask_name("file")))
	_delete_btn = _btn("Hapus", _delete_selected)
	actions.add_child(_delete_btn)
	box.add_child(actions)

	_name_row = HBoxContainer.new()
	_name_row.visible = false
	_name_edit = LineEdit.new()
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.custom_minimum_size = Vector2(0, 44)
	_name_edit.placeholder_text = "nama..."
	_name_edit.text_submitted.connect(func(_t: String) -> void: _confirm_name())
	_name_row.add_child(_name_edit)
	_name_row.add_child(_btn("OK", _confirm_name))
	_name_row.add_child(_btn("Batal", func() -> void: _name_row.visible = false))
	box.add_child(_name_row)

	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 16)
	_status.modulate = Color(1, 1, 1, 0.75)
	box.add_child(_status)
	_refresh(true)


func on_tick() -> void:
	_refresh(false)


func _btn(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 44)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	return b


func _refresh(force: bool) -> void:
	if not pc.vfs.is_dir(path):
		path = VirtualFS.HOME
		force = true
	_entries = pc.vfs.list(path)
	var sig := path
	for e in _entries:
		sig += "|%s:%d" % [e["name"], int(e["size"])]
	if not force and sig == _signature:
		return
	_signature = sig
	var selected_name := ""
	var sel := _list.get_selected_items()
	if not sel.is_empty() and sel[0] < _entries.size():
		selected_name = str(_entries[sel[0]]["name"])
	_list.clear()
	for e in _entries:
		var text: String
		if e["type"] == "dir":
			text = "[Folder]  %s" % e["name"]
		else:
			text = "%s   (%d B)" % [e["name"], int(e["size"])]
		_list.add_item(text)
	for i in _entries.size():
		if str(_entries[i]["name"]) == selected_name:
			_list.select(i)
	_path_label.text = "  " + path
	if _entries.is_empty():
		_status.text = "Folder kosong."


func _navigate(p: String) -> void:
	if pc.vfs.is_dir(p):
		path = p
		_status.text = ""
		_refresh(true)


func _go_up() -> void:
	_navigate(path.get_base_dir())


func _selected_entry() -> Dictionary:
	var sel := _list.get_selected_items()
	if sel.is_empty() or sel[0] >= _entries.size():
		return {}
	return _entries[sel[0]]


func _open_selected() -> void:
	var e := _selected_entry()
	if e.is_empty():
		_status.text = "Pilih item dulu."
		return
	var full := path.path_join(str(e["name"]))
	if e["type"] == "dir":
		_navigate(full)
	else:
		desktop.open_app("editor", {"path": full})


func _ask_name(kind: String) -> void:
	_pending = kind
	_name_edit.text = ""
	_name_edit.placeholder_text = "nama folder baru..." if kind == "dir" else "nama file baru..."
	_name_row.visible = true
	_name_edit.grab_focus()


func _confirm_name() -> void:
	var nm := _name_edit.text.strip_edges()
	if nm == "" or nm.contains("/"):
		_status.text = "Nama tidak valid."
		return
	var full := path.path_join(nm)
	var err := pc.vfs.make_dir(full) if _pending == "dir" else pc.vfs.write_file(full, "")
	_status.text = ("Gagal: " + err) if err != "" else "Dibuat: " + nm
	if err == "":
		_name_row.visible = false
		_refresh(true)


func _delete_selected() -> void:
	var e := _selected_entry()
	if e.is_empty():
		_status.text = "Pilih item dulu."
		return
	if not _confirming:
		_confirming = true
		_confirm_token += 1
		var token := _confirm_token
		_delete_btn.text = "Yakin hapus?"
		get_tree().create_timer(3.0).timeout.connect(func() -> void: _reset_confirm(token))
		return
	var err := pc.vfs.remove(path.path_join(str(e["name"])), true)
	_status.text = ("Gagal: " + err) if err != "" else "Dihapus: %s" % e["name"]
	_reset_confirm(_confirm_token)
	_refresh(true)


func _reset_confirm(token: int) -> void:
	if token == _confirm_token and is_instance_valid(_delete_btn):
		_confirming = false
		_delete_btn.text = "Hapus"
