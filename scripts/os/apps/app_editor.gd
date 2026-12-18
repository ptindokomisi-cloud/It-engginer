extends OSApp
## Editor Teks sederhana untuk berkas pada sistem berkas virtual.

var _path_edit: LineEdit
var _text: TextEdit
var _status: Label


func _init() -> void:
	app_title = "Editor Teks"
	default_size = Vector2(620, 420)


func _build() -> void:
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.add_theme_constant_override("separation", 6)
	add_child(box)

	var top := HBoxContainer.new()
	_path_edit = LineEdit.new()
	_path_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_path_edit.custom_minimum_size = Vector2(0, 44)
	_path_edit.placeholder_text = "/home/engineer/Dokumen/catatan.txt"
	_path_edit.text_submitted.connect(func(_t: String) -> void: _load())
	top.add_child(_path_edit)
	top.add_child(_btn("Muat", _load))
	top.add_child(_btn("Simpan", _save))
	box.add_child(top)

	_text = TextEdit.new()
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text.add_theme_font_size_override("font_size", 20)
	box.add_child(_text)

	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 16)
	_status.modulate = Color(1, 1, 1, 0.75)
	box.add_child(_status)


func open_args(args: Dictionary) -> void:
	var p := str(args.get("path", ""))
	if p != "":
		_path_edit.text = p
		_load()


func _btn(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(90, 44)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	return b


func _full_path() -> String:
	return pc.vfs.normalize(_path_edit.text.strip_edges(), VirtualFS.HOME + "/Dokumen")


func _load() -> void:
	if _path_edit.text.strip_edges() == "":
		_status.text = "Isi kolom jalur file dulu."
		return
	var content: Variant = pc.vfs.read_file(_full_path())
	if content == null:
		_status.text = "File tidak ditemukan (akan dibuat saat disimpan)."
		_text.text = ""
		return
	_text.text = str(content)
	_status.text = "Dimuat: %d karakter." % _text.text.length()


func _save() -> void:
	if _path_edit.text.strip_edges() == "":
		_status.text = "Isi kolom jalur file dulu (mis. catatan2.txt)."
		return
	var err := pc.vfs.write_file(_full_path(), _text.text)
	_status.text = ("Gagal menyimpan: " + err) if err != "" else "Tersimpan (%d karakter)." % _text.text.length()
