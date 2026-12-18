class_name VirtualFS
extends RefCounted
## Sistem berkas virtual (gaya Unix) untuk komputer dalam game.
## Fungsi pengubah mengembalikan String galat ("" = berhasil).

const HOME := "/home/engineer"
const SYSTEM_DIRS: Array[String] = ["/etc", "/var", "/usr", "/bin"]

var root: Dictionary = {}


func _init() -> void:
	reset_default()


func reset_default() -> void:
	root = {"type": "dir", "children": {}}
	for d in ["/home/engineer/Dokumen", "/home/engineer/Unduhan", "/home/engineer/Gambar",
			"/etc", "/var/log", "/usr/share", "/bin"]:
		_force_dir(d)
	_force_file("/home/engineer/baca-saya.txt",
			"Selamat datang di ITOS!\n\nIni komputer pertamamu. Dari sini kamu akan merakit PC,\n"
			+ "menjalankan AI, dan akhirnya membangun data center.\n\n"
			+ "Coba buka Terminal dan ketik 'help', atau jelajahi berkas lewat aplikasi Berkas.\n")
	_force_file("/home/engineer/Dokumen/catatan.txt",
			"Catatan engineer\n- Beli RAM tambahan\n- Pelajari dasar jaringan\n")
	_force_file("/etc/hostname", "engineer-pc\n")
	_force_file("/etc/os-release", "NAME=ITOS\nVERSION=1.0\n")
	_force_file("/var/log/boot.log", "[ok] kernel dimuat\n[ok] layanan sistem dimulai\n")


func normalize(path: String, cwd := "/") -> String:
	var p := path
	if p == "~" or p.begins_with("~/"):
		p = HOME + p.substr(1)
	var full := p if p.begins_with("/") else cwd.path_join(p)
	var parts := PackedStringArray()
	for seg in full.split("/", false):
		if seg == ".":
			continue
		if seg == "..":
			if parts.size() > 0:
				parts.remove_at(parts.size() - 1)
		else:
			parts.append(seg)
	return "/" + "/".join(parts)


func node_at(path: String) -> Variant:
	var n: Dictionary = root
	for seg in path.split("/", false):
		if n["type"] != "dir" or not n["children"].has(seg):
			return null
		n = n["children"][seg]
	return n


func exists(path: String) -> bool:
	return node_at(path) != null


func is_dir(path: String) -> bool:
	var n: Variant = node_at(path)
	return n != null and n["type"] == "dir"


func is_protected(path: String) -> bool:
	if path == "/" or path == "/home" or path == HOME:
		return true
	for d in SYSTEM_DIRS:
		if path == d or path.begins_with(d + "/"):
			return true
	return false


func list(path: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var n: Variant = node_at(path)
	if n == null or n["type"] != "dir":
		return out
	for key in n["children"]:
		var c: Dictionary = n["children"][key]
		out.append({"name": key, "type": c["type"], "size": _size(c)})
	out.sort_custom(_entry_less)
	return out


func read_file(path: String) -> Variant:
	var n: Variant = node_at(path)
	if n == null or n["type"] != "file":
		return null
	return n["content"]


func write_file(path: String, content: String, append := false) -> String:
	if is_protected(path):
		return "izin ditolak"
	var parent: Variant = node_at(path.get_base_dir())
	if parent == null or parent["type"] != "dir":
		return "direktori tidak ada"
	var fname := path.get_file()
	if fname == "":
		return "nama file tidak valid"
	var ch: Dictionary = parent["children"]
	if ch.has(fname):
		if ch[fname]["type"] == "dir":
			return "adalah direktori"
		ch[fname]["content"] = (str(ch[fname]["content"]) + content) if append else content
	else:
		ch[fname] = {"type": "file", "content": content}
	return ""


func make_dir(path: String) -> String:
	if is_protected(path):
		return "izin ditolak"
	if exists(path):
		return "sudah ada"
	var parent: Variant = node_at(path.get_base_dir())
	if parent == null or parent["type"] != "dir":
		return "direktori induk tidak ada"
	if path.get_file() == "":
		return "nama tidak valid"
	parent["children"][path.get_file()] = {"type": "dir", "children": {}}
	return ""


func remove(path: String, recursive := false) -> String:
	if is_protected(path):
		return "izin ditolak"
	var n: Variant = node_at(path)
	if n == null:
		return "tidak ditemukan"
	if n["type"] == "dir" and not recursive:
		return "adalah direktori (gunakan -r)"
	var parent: Variant = node_at(path.get_base_dir())
	parent["children"].erase(path.get_file())
	return ""


func to_dict() -> Dictionary:
	return root.duplicate(true)


func from_dict(d: Dictionary) -> void:
	if d.get("type") == "dir" and d.get("children") is Dictionary:
		root = d.duplicate(true)


func _size(node: Dictionary) -> int:
	if node["type"] == "file":
		return str(node["content"]).length()
	var total := 0
	for key in node["children"]:
		total += _size(node["children"][key])
	return total


func _entry_less(a: Dictionary, b: Dictionary) -> bool:
	if a["type"] != b["type"]:
		return a["type"] == "dir"
	return String(a["name"]).naturalnocasecmp_to(String(b["name"])) < 0


func _force_dir(path: String) -> void:
	var n: Dictionary = root
	for seg in path.split("/", false):
		if not n["children"].has(seg):
			n["children"][seg] = {"type": "dir", "children": {}}
		n = n["children"][seg]


func _force_file(path: String, content: String) -> void:
	_force_dir(path.get_base_dir())
	var parent: Dictionary = node_at(path.get_base_dir())
	parent["children"][path.get_file()] = {"type": "file", "content": content}
