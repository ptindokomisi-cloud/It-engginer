extends OSApp
## Browser ITNet: halaman dalam game (itnet://), navigasi maju/mundur, tautan.

const HOME_URL := "itnet://home"

const PAGES := {
	"itnet://home": "[font_size=30][b]ITNet[/b][/font_size]\nSelamat datang di jaringan dalam game.\n\n"
		+ "[url=itnet://toko]Katalog Toko Hardware[/url]\n"
		+ "[url=itnet://panduan]Panduan Pemula IT[/url]\n"
		+ "[url=itnet://berita]Berita Teknologi[/url]\n"
		+ "[url=itnet://tentang]Tentang game ini[/url]\n",
	"itnet://toko": "[font_size=26][b]Katalog Toko Hardware[/b][/font_size]\n[i]Harga referensi dalam dolar.[/i]\n\n"
		+ "[b]Prosesor (CPU)[/b]\n  Quadcore Q4-3000 (4 core, 3.0 GHz) - $89\n  Hexcore H6-3600 (6 core, 3.6 GHz) - $159\n  Octacore O8-4200 (8 core, 4.2 GHz) - $299\n\n"
		+ "[b]Memori (RAM)[/b]\n  8 GB DDR4 - $32\n  16 GB DDR4 - $58\n  32 GB DDR4 - $110\n\n"
		+ "[b]Kartu Grafis (GPU)[/b]\n  Nova G3 8 GB - $249\n  Nova G7 12 GB - $549\n\n"
		+ "[b]Penyimpanan[/b]\n  SSD 256 GB - $29\n  SSD 1 TB - $79\n  HDD 4 TB - $85\n\n"
		+ "[b]Catu Daya (PSU)[/b]\n  450 W - $45\n  750 W - $95\n\n[url=itnet://home]Kembali ke beranda[/url]\n",
	"itnet://panduan": "[font_size=26][b]Panduan Pemula IT[/b][/font_size]\n\n"
		+ "[b]CPU[/b] mengerjakan perintah. Makin banyak core dan GHz, makin cepat.\n"
		+ "[b]RAM[/b] adalah memori kerja. Kurang RAM membuat komputer melambat.\n"
		+ "[b]GPU[/b] mempercepat grafis dan beban kerja AI.\n"
		+ "[b]SSD[/b] jauh lebih cepat daripada HDD.\n"
		+ "[b]PSU[/b] harus cukup kuat untuk semua komponen.\n\n"
		+ "Di Terminal, coba: [b]ls[/b], [b]cd Dokumen[/b], [b]cat catatan.txt[/b], [b]ps[/b], [b]neofetch[/b].\n\n"
		+ "[url=itnet://home]Kembali ke beranda[/url]\n",
	"itnet://berita": "[font_size=26][b]Berita Teknologi[/b][/font_size]\n\n"
		+ "- Harga SSD turun, perakit PC bersorak.\n"
		+ "- Pusat data baru dibuka di distrik industri.\n"
		+ "- Kebutuhan listrik beban kerja AI terus naik.\n\n"
		+ "[url=itnet://home]Kembali ke beranda[/url]\n",
	"itnet://tentang": "[font_size=26][b]Tentang[/b][/font_size]\n\nIT Engineer City, versi 0.2.\n"
		+ "Browser ini hanya membuka halaman dalam game (itnet://).\n\n"
		+ "[url=itnet://home]Kembali ke beranda[/url]\n",
}

var _view: RichTextLabel
var _address: LineEdit
var _back: Button
var _forward: Button
var _history: Array[String] = []
var _pos := -1


func _init() -> void:
	app_title = "Browser"
	default_size = Vector2(680, 460)


func _build() -> void:
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.add_theme_constant_override("separation", 6)
	add_child(box)

	var bar := HBoxContainer.new()
	_back = _btn("<", func() -> void: _step(-1))
	_forward = _btn(">", func() -> void: _step(1))
	bar.add_child(_back)
	bar.add_child(_forward)
	bar.add_child(_btn("Beranda", func() -> void: navigate(HOME_URL)))
	_address = LineEdit.new()
	_address.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_address.custom_minimum_size = Vector2(0, 44)
	_address.text_submitted.connect(func(t: String) -> void: navigate(t))
	bar.add_child(_address)
	bar.add_child(_btn("Buka", func() -> void: navigate(_address.text)))
	box.add_child(bar)

	var panel := PanelContainer.new()
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.96, 0.97, 0.98)
	sb.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", sb)
	box.add_child(panel)
	_view = RichTextLabel.new()
	_view.bbcode_enabled = true
	_view.add_theme_color_override("default_color", Color(0.1, 0.12, 0.16))
	_view.add_theme_color_override("meta_color", Color(0.05, 0.35, 0.75))
	_view.add_theme_font_size_override("normal_font_size", 20)
	_view.add_theme_font_size_override("bold_font_size", 20)
	_view.meta_clicked.connect(func(meta: Variant) -> void: navigate(str(meta)))
	panel.add_child(_view)
	navigate(HOME_URL)


func _btn(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(52, 44)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	return b


## Buka URL. Mengembalikan true jika halaman ditemukan.
func navigate(raw: String, record := true) -> bool:
	var url := raw.strip_edges().to_lower()
	if url == "":
		return false
	if not url.contains("://"):
		url = "itnet://" + url
	var found := true
	if url.begins_with("http://") or url.begins_with("https://"):
		_view.text = ""
		_view.append_text("[font_size=26][b]Tidak ada koneksi[/b][/font_size]\n\n"
				+ "Browser ini hanya terhubung ke jaringan dalam game (itnet://).\n\n"
				+ "[url=itnet://home]Kembali ke beranda[/url]")
		found = false
	elif PAGES.has(url):
		_view.text = ""
		_view.append_text(PAGES[url])
	else:
		_view.text = ""
		_view.append_text("[font_size=26][b]404[/b][/font_size]\nHalaman tidak ditemukan: %s\n\n[url=itnet://home]Kembali ke beranda[/url]" % url.replace("[", "[lb]"))
		found = false
	_address.text = url
	if record:
		if _pos < _history.size() - 1:
			_history.resize(_pos + 1)
		_history.append(url)
		_pos = _history.size() - 1
	_update_buttons()
	return found


func current_url() -> String:
	return _address.text


func _step(delta: int) -> void:
	var target := _pos + delta
	if target < 0 or target >= _history.size():
		return
	_pos = target
	navigate(_history[_pos], false)


func _update_buttons() -> void:
	_back.disabled = _pos <= 0
	_forward.disabled = _pos >= _history.size() - 1
