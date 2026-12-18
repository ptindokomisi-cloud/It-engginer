extends OSApp
## Terminal ITOS: perintah bergaya Unix pada berkas virtual dan proses nyata PC.

var cwd := VirtualFS.HOME

var _out: RichTextLabel
var _input: LineEdit
var _prompt: Label
var _history: Array[String] = []
var _hist_pos := 0
var _clear_requested := false


func _init() -> void:
	app_title = "Terminal"
	default_size = Vector2(720, 450)


func _build() -> void:
	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["Menlo", "Consolas", "DejaVu Sans Mono", "monospace"])
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.add_theme_constant_override("separation", 4)
	add_child(box)

	var panel := PanelContainer.new()
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.04, 0.06)
	sb.set_content_margin_all(8)
	panel.add_theme_stylebox_override("panel", sb)
	box.add_child(panel)
	_out = RichTextLabel.new()
	_out.bbcode_enabled = true
	_out.scroll_following = true
	_out.add_theme_font_override("normal_font", mono)
	_out.add_theme_font_size_override("normal_font_size", 18)
	panel.add_child(_out)

	var quick := HBoxContainer.new()
	for cmd in ["help", "ls", "pwd", "ps", "neofetch", "clear"]:
		var b := Button.new()
		b.text = cmd
		b.custom_minimum_size = Vector2(0, 40)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func() -> void: _submit(cmd))
		quick.add_child(b)
	box.add_child(quick)

	var row := HBoxContainer.new()
	_prompt = Label.new()
	_prompt.add_theme_font_override("font", mono)
	_prompt.add_theme_font_size_override("font_size", 18)
	row.add_child(_prompt)
	_input = LineEdit.new()
	_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_input.custom_minimum_size = Vector2(0, 44)
	_input.add_theme_font_override("font", mono)
	_input.add_theme_font_size_override("font_size", 18)
	_input.placeholder_text = "ketik perintah..."
	_input.text_submitted.connect(_submit)
	_input.gui_input.connect(_on_input_key)
	row.add_child(_input)
	var send := Button.new()
	send.text = "Kirim"
	send.custom_minimum_size = Vector2(80, 44)
	send.focus_mode = Control.FOCUS_NONE
	send.pressed.connect(func() -> void: _submit(_input.text))
	row.add_child(send)
	box.add_child(row)

	_update_prompt()
	_out.append_text("Terminal ITOS. Ketik 'help' untuk daftar perintah.\n")


func _update_prompt() -> void:
	var shown := cwd
	if cwd == VirtualFS.HOME:
		shown = "~"
	elif cwd.begins_with(VirtualFS.HOME + "/"):
		shown = "~" + cwd.substr(VirtualFS.HOME.length())
	_prompt.text = "engineer@%s:%s$" % [pc.hostname, shown]


func _on_input_key(event: InputEvent) -> void:
	if event is InputEventKey and (event as InputEventKey).pressed and not _history.is_empty():
		var key := (event as InputEventKey).keycode
		if key == KEY_UP:
			_hist_pos = maxi(_hist_pos - 1, 0)
			_input.text = _history[_hist_pos]
			_input.caret_column = _input.text.length()
			_input.accept_event()
		elif key == KEY_DOWN:
			_hist_pos = mini(_hist_pos + 1, _history.size())
			_input.text = _history[_hist_pos] if _hist_pos < _history.size() else ""
			_input.caret_column = _input.text.length()
			_input.accept_event()


func _submit(text: String) -> void:
	var line := text.strip_edges()
	_input.clear()
	_out.append_text("[color=#6ee7a8]%s[/color] %s\n" % [_prompt.text, _esc(line)])
	if line == "":
		return
	_history.append(line)
	_hist_pos = _history.size()
	var result := run_command(line)
	if _clear_requested:
		_out.clear()
		_clear_requested = false
	if result != "":
		_out.append_text(_esc(result) + "\n")
	_update_prompt()
	_input.grab_focus()


func _esc(s: String) -> String:
	return s.replace("[", "[lb]")


## Jalankan satu baris perintah dan kembalikan keluaran teks biasa.
func run_command(line: String) -> String:
	var tokens := _tokenize(line)
	if tokens.is_empty():
		return ""
	var redirect := ""
	var append := false
	for i in tokens.size():
		if tokens[i] == ">" or tokens[i] == ">>":
			if i + 1 >= tokens.size():
				return "sintaks: nama file setelah '>' diperlukan"
			append = tokens[i] == ">>"
			redirect = tokens[i + 1]
			tokens = tokens.slice(0, i)
			break
	if tokens.is_empty():
		return ""
	var out := _dispatch(tokens)
	if redirect != "":
		var err := pc.vfs.write_file(pc.vfs.normalize(redirect, cwd),
				out + "\n" if out != "" else "", append)
		return "%s: %s" % [redirect, err] if err != "" else ""
	return out


func _tokenize(line: String) -> PackedStringArray:
	var tokens := PackedStringArray()
	var cur := ""
	var quote := ""
	var has_token := false
	for ch in line:
		if quote != "":
			if ch == quote:
				quote = ""
			else:
				cur += ch
		elif ch == "\"" or ch == "'":
			quote = ch
			has_token = true
		elif ch == " " or ch == "\t":
			if has_token or cur != "":
				tokens.append(cur)
				cur = ""
				has_token = false
		else:
			cur += ch
	if has_token or cur != "":
		tokens.append(cur)
	return tokens


func _dispatch(tokens: PackedStringArray) -> String:
	var args := tokens.slice(1)
	match tokens[0]:
		"help": return _cmd_help()
		"ls": return _cmd_ls(args)
		"cd": return _cmd_cd(args)
		"pwd": return cwd
		"cat": return _cmd_cat(args)
		"mkdir": return _cmd_mkdir(args)
		"touch": return _cmd_touch(args)
		"rm": return _cmd_rm(args)
		"echo": return " ".join(args)
		"clear":
			_clear_requested = true
			return ""
		"whoami": return "engineer"
		"hostname": return pc.hostname
		"uname": return "ITOS 1.0 %s x86_64" % pc.hostname if args.has("-a") else "ITOS"
		"date": return _cmd_date()
		"uptime": return "aktif selama " + _fmt_uptime(pc.uptime_seconds())
		"ps": return _cmd_ps()
		"kill": return _cmd_kill(args)
		"free": return _cmd_free()
		"df": return _cmd_df()
		"neofetch": return _cmd_neofetch()
		"ping": return _cmd_ping(args)
		"history": return _cmd_history()
		"shutdown":
			desktop.call_deferred("request_power", "off")
			return "Mematikan sistem..."
		"reboot":
			desktop.call_deferred("request_power", "restart")
			return "Memulai ulang..."
		"exit":
			desktop.call_deferred("close_window_for", self)
			return ""
	return "%s: perintah tidak ditemukan. Ketik 'help'." % tokens[0]


func _cmd_help() -> String:
	return "\n".join([
		"Perintah tersedia:",
		"  ls [-l] [path]    daftar isi direktori",
		"  cd [path]         pindah direktori (~ = beranda)",
		"  pwd               direktori saat ini",
		"  cat <file>        tampilkan isi file",
		"  mkdir <dir>       buat direktori",
		"  touch <file>      buat file kosong",
		"  rm [-r] <path>    hapus file/direktori",
		"  echo <teks> [> file | >> file]",
		"  ps                daftar proses",
		"  kill <pid>        hentikan aplikasi",
		"  free, df, uptime  memori, disk, waktu aktif",
		"  neofetch          info sistem",
		"  ping localhost    uji jaringan lokal",
		"  date, whoami, hostname, uname [-a], history",
		"  clear, exit, shutdown, reboot",
	])


func _cmd_ls(args: PackedStringArray) -> String:
	var long := false
	var target := cwd
	for a in args:
		if a.begins_with("-"):
			long = long or a.contains("l")
		else:
			target = pc.vfs.normalize(a, cwd)
	if not pc.vfs.exists(target):
		return "ls: %s: tidak ditemukan" % target
	if not pc.vfs.is_dir(target):
		return target.get_file()
	var lines := PackedStringArray()
	for e in pc.vfs.list(target):
		var is_d: bool = e["type"] == "dir"
		var nm: String = str(e["name"]) + ("/" if is_d else "")
		if long:
			lines.append("%s %8d  %s" % ["d" if is_d else "-", int(e["size"]), nm])
		else:
			lines.append(nm)
	return "\n".join(lines) if long else "  ".join(lines)


func _cmd_cd(args: PackedStringArray) -> String:
	var target := VirtualFS.HOME if args.is_empty() else pc.vfs.normalize(args[0], cwd)
	if not pc.vfs.exists(target):
		return "cd: %s: tidak ditemukan" % target
	if not pc.vfs.is_dir(target):
		return "cd: %s: bukan direktori" % target
	cwd = target
	return ""


func _cmd_cat(args: PackedStringArray) -> String:
	if args.is_empty():
		return "cat: sebutkan nama file"
	var parts := PackedStringArray()
	for a in args:
		var path := pc.vfs.normalize(a, cwd)
		var content: Variant = pc.vfs.read_file(path)
		if content == null:
			parts.append("cat: %s: %s" % [a, "adalah direktori" if pc.vfs.is_dir(path) else "tidak ditemukan"])
		else:
			parts.append(str(content).trim_suffix("\n"))
	return "\n".join(parts)


func _cmd_mkdir(args: PackedStringArray) -> String:
	if args.is_empty():
		return "mkdir: sebutkan nama direktori"
	var errs := PackedStringArray()
	for a in args:
		var err := pc.vfs.make_dir(pc.vfs.normalize(a, cwd))
		if err != "":
			errs.append("mkdir: %s: %s" % [a, err])
	return "\n".join(errs)


func _cmd_touch(args: PackedStringArray) -> String:
	if args.is_empty():
		return "touch: sebutkan nama file"
	var errs := PackedStringArray()
	for a in args:
		var path := pc.vfs.normalize(a, cwd)
		if pc.vfs.exists(path):
			continue
		var err := pc.vfs.write_file(path, "")
		if err != "":
			errs.append("touch: %s: %s" % [a, err])
	return "\n".join(errs)


func _cmd_rm(args: PackedStringArray) -> String:
	var recursive := false
	var targets := PackedStringArray()
	for a in args:
		if a.begins_with("-"):
			recursive = recursive or a.contains("r")
		else:
			targets.append(a)
	if targets.is_empty():
		return "rm: sebutkan file yang dihapus"
	var errs := PackedStringArray()
	for t in targets:
		var err := pc.vfs.remove(pc.vfs.normalize(t, cwd), recursive)
		if err != "":
			errs.append("rm: %s: %s" % [t, err])
	return "\n".join(errs)


func _cmd_date() -> String:
	if desktop.clock_provider.is_valid():
		return str(desktop.clock_provider.call())
	return "waktu tidak tersedia"


func _cmd_ps() -> String:
	var lines := PackedStringArray(["  PID   CPU%  MEM(MB)  NAMA"])
	for p in pc.processes:
		lines.append("%5d  %5.1f  %7d  %s" % [int(p["pid"]), float(p["cpu"]), int(p["mem_mb"]), p["name"]])
	return "\n".join(lines)


func _cmd_kill(args: PackedStringArray) -> String:
	if args.is_empty() or not args[0].is_valid_int():
		return "kill: gunakan 'kill <pid>'"
	var pid := args[0].to_int()
	var err: String = desktop.kill_process(pid)
	return "kill: %s" % err if err != "" else "proses %d dihentikan" % pid


func _cmd_free() -> String:
	var total := pc.ram_total_mb()
	return "        total     terpakai   bebas (MB)\nMem: %9d  %9d  %9d" % [
			int(total), int(pc.ram_used_mb), int(total - pc.ram_used_mb)]


func _cmd_df() -> String:
	var total := pc.disk_total_gb()
	var used := pc.disk_used_gb()
	return "Sistem berkas   Ukuran  Terpakai  Sisa\n/dev/sda1      %5.0fG    %5.1fG  %5.1fG" % [total, used, total - used]


func _cmd_neofetch() -> String:
	var cpu_info: Dictionary = pc.cpu
	return "\n".join([
		"engineer@%s" % pc.hostname,
		"-----------------",
		"OS     : %s" % pc.os_name,
		"Uptime : %s" % _fmt_uptime(pc.uptime_seconds()),
		"CPU    : %s (%d core @ %.1f GHz)" % [cpu_info["model"], cpu_info["cores"], cpu_info["ghz"]],
		"GPU    : %s" % pc.gpu["model"],
		"RAM    : %d / %d MB" % [int(pc.ram_used_mb), int(pc.ram_total_mb())],
		"Disk   : %.1f / %.0f GB" % [pc.disk_used_gb(), pc.disk_total_gb()],
	])


func _cmd_ping(args: PackedStringArray) -> String:
	if args.is_empty():
		return "ping: sebutkan host"
	var host := args[0]
	if host == "localhost" or host == "127.0.0.1":
		var lines := PackedStringArray(["PING %s (127.0.0.1)" % host])
		for i in 3:
			lines.append("64 byte dari 127.0.0.1: seq=%d waktu=0.0%d ms" % [i + 1, randi_range(2, 9)])
		lines.append("3 paket terkirim, 3 diterima, 0% hilang")
		return "\n".join(lines)
	return "ping: %s: jaringan tidak terjangkau" % host


func _cmd_history() -> String:
	var lines := PackedStringArray()
	for i in _history.size():
		lines.append("%4d  %s" % [i + 1, _history[i]])
	return "\n".join(lines)


func _fmt_uptime(sec: float) -> String:
	var s := int(sec)
	return "%02d:%02d:%02d" % [s / 3600, (s % 3600) / 60, s % 60]
