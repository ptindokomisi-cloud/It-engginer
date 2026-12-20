class_name Building
extends Node3D
## Gedung prosedural bergaya. Origin = tengah dasar gedung, sisi depan menghadap +Z.
## Visual digabung lewat MeshBatch (sedikit draw call); tabrakan terpisah.
## Gedung yang bisa dimasuki berupa cangkang berongga dengan pintu fungsional.

const WALL := 0.4
const DOOR_W := 1.8
const DOOR_H := 2.5
const CEIL_H := 4.2

var door: Door = null
var building_name := ""
var style := "office"
var size := Vector3(20, 8, 16)
var wall_color := Color(0.7, 0.7, 0.72)
var accent := Color(0.2, 0.5, 0.9)
var enterable := true

var _vis := MeshBatch.new()
var _glass := MeshBatch.new()
var _inner := MeshBatch.new()
var _rng := RandomNumberGenerator.new()
var _facade: Material
var _frame_mat: Material
var _trim_mat: Material
var _dark_mat: Material
var _accent_mat: Material
var _ac_mat: Material
var _fan_mat: Material


## spec: name, size, wall, accent, enter, style
func build(spec: Dictionary) -> void:
	building_name = spec["name"]
	size = spec["size"]
	wall_color = spec["wall"]
	accent = spec["accent"]
	enterable = spec["enter"]
	style = spec["style"]
	name = building_name.replace(" ", "")
	_rng.seed = hash(building_name)
	_setup_materials()
	if enterable:
		_shell()
	else:
		_wall(size, Vector3(0.0, size.y * 0.5, 0.0))
	_plinth()
	_roof()
	_facade_windows()
	_style_details()
	if enterable:
		_entrance()
	_sign()
	_vis.instance(self)
	_glass.instance(self, false)
	_inner.instance(self, false)


func _setup_materials() -> void:
	var lift := Color(minf(wall_color.r * 1.35, 1.0), minf(wall_color.g * 1.35, 1.0), minf(wall_color.b * 1.35, 1.0))
	match style:
		"warehouse":
			_facade = Mats.pbr("metal", lift, 3.0, 0.45, 0.55)
		"datacenter":
			_facade = Mats.pbr("panel", Color(1.7, 1.7, 1.8), 3.0, 0.45, 0.5)
		"industrial", "residential":
			_facade = Mats.pbr("brick", Color(1.0, 0.93, 0.88), 3.2, 0.9)
		"apartment", "store", "workshop":
			_facade = Mats.pbr("plaster", lift, 3.0, 0.9)
		_:
			_facade = Mats.pbr("concrete", lift, 5.0, 0.85)
	_frame_mat = Mats.flat(Color(0.1, 0.11, 0.13), 0.4, 0.7)
	_trim_mat = Mats.pbr("concrete", Color(0.9, 0.9, 0.9), 4.0, 0.8)
	_dark_mat = Mats.pbr("concrete", Color(0.55, 0.55, 0.57), 3.0, 0.9)
	_accent_mat = Mats.pbr("plaster", accent, 3.0, 0.5)
	_ac_mat = Mats.flat(Color(0.78, 0.8, 0.83), 0.5, 0.4)
	_fan_mat = Mats.flat(Color(0.06, 0.06, 0.07), 0.6, 0.4)


# --- Dinding dan cangkang -----------------------------------------------

func _wall(sz: Vector3, pos: Vector3) -> void:
	Geo.collider(self, sz, pos)
	_vis.box(sz, pos, _facade)


func _shell() -> void:
	var w := size.x
	var h := size.y
	var d := size.z
	var t := WALL
	if style == "apartment":
		_apartment_walls()
	else:
		_wall(Vector3(w, h, t), Vector3(0.0, h * 0.5, -d * 0.5 + t * 0.5))
		_wall(Vector3(t, h, d - 2.0 * t), Vector3(-w * 0.5 + t * 0.5, h * 0.5, 0.0))
		_wall(Vector3(t, h, d - 2.0 * t), Vector3(w * 0.5 - t * 0.5, h * 0.5, 0.0))
	var seg := (w - DOOR_W) * 0.5
	var fz := d * 0.5 - t * 0.5
	_wall(Vector3(seg, h, t), Vector3(-(DOOR_W * 0.5 + seg * 0.5), h * 0.5, fz))
	_wall(Vector3(seg, h, t), Vector3(DOOR_W * 0.5 + seg * 0.5, h * 0.5, fz))
	_wall(Vector3(DOOR_W, h - DOOR_H, t), Vector3(0.0, DOOR_H + (h - DOOR_H) * 0.5, fz))
	_interior_lining()

	var light := OmniLight3D.new()
	light.position = Vector3(0.0, 2.7, 0.0)
	light.omni_range = maxf(w, d) * 0.8
	light.light_energy = 1.5
	light.omni_attenuation = 1.4
	light.shadow_enabled = false
	add_child(light)

	door = Door.new()
	door.position = Vector3(-DOOR_W * 0.5 + 0.02, 0.0, fz)
	add_child(door)
	door.build(DOOR_W - 0.04, DOOR_H - 0.03)
	InteractProxy.create(self, door, Vector3(DOOR_W, DOOR_H, 0.5), Vector3(0.0, DOOR_H * 0.5, fz))


func _interior_lining() -> void:
	var w := size.x
	var d := size.z
	var t := WALL
	var paint := Mats.pbr("plaster", Color(0.95, 0.94, 0.91), 3.0, 0.9)
	var floor_mat: Material = Mats.pbr("wood", Color(1.9, 1.7, 1.45), 2.0, 0.5) if style == "apartment" \
			else Mats.pbr("tile", Color(0.82, 0.84, 0.86), 2.0, 0.35)
	if style == "datacenter" or style == "server":
		paint = Mats.pbr("panel", Color(1.9, 1.9, 2.0), 3.0, 0.5, 0.3)
		floor_mat = Mats.pbr("concrete", Color(0.75, 0.78, 0.8), 3.0, 0.7)
	var ih := CEIL_H
	var seg := (w - DOOR_W) * 0.5 - t
	# Apartemen punya jendela asli: dinding samping memakai plester fasad (hangat) tanpa lapisan cat.
	if style != "apartment":
		_inner.box(Vector3(w - 2.0 * t, ih, 0.03), Vector3(0.0, ih * 0.5, -d * 0.5 + t + 0.015), paint)
		_inner.box(Vector3(0.03, ih, d - 2.0 * t), Vector3(-w * 0.5 + t + 0.015, ih * 0.5, 0.0), paint)
		_inner.box(Vector3(0.03, ih, d - 2.0 * t), Vector3(w * 0.5 - t - 0.015, ih * 0.5, 0.0), paint)
	var fz := d * 0.5 - t - 0.015
	_inner.box(Vector3(seg, ih, 0.03), Vector3(-(DOOR_W * 0.5 + seg * 0.5), ih * 0.5, fz), paint)
	_inner.box(Vector3(seg, ih, 0.03), Vector3(DOOR_W * 0.5 + seg * 0.5, ih * 0.5, fz), paint)
	_inner.box(Vector3(DOOR_W, ih - DOOR_H, 0.03), Vector3(0.0, DOOR_H + (ih - DOOR_H) * 0.5, fz), paint)
	# Lantai dan plafon
	_inner.box(Vector3(w - 2.0 * t, 0.02, d - 2.0 * t), Vector3(0.0, 0.025, 0.0), floor_mat)
	_inner.box(Vector3(w - 2.0 * t, 0.3, d - 2.0 * t), Vector3(0.0, CEIL_H - 0.15, 0.0),
			Mats.flat(Color(0.94, 0.94, 0.96), 0.9))
	# Plint (baseboard)
	var base := Mats.flat(Color(0.2, 0.2, 0.22), 0.6)
	_inner.box(Vector3(w - 2.0 * t, 0.12, 0.04), Vector3(0.0, 0.09, -d * 0.5 + t + 0.04), base)
	_inner.box(Vector3(0.04, 0.12, d - 2.0 * t), Vector3(-w * 0.5 + t + 0.04, 0.09, 0.0), base)
	_inner.box(Vector3(0.04, 0.12, d - 2.0 * t), Vector3(w * 0.5 - t - 0.04, 0.09, 0.0), base)
	# Panel lampu langit-langit
	var lamp := Mats.emissive(Color(1.0, 0.95, 0.85), 2.2)
	var nx := clampi(int((w - 2.0) / 5.0), 1, 5)
	var nz := clampi(int((d - 2.0) / 5.0), 1, 4)
	for ix in nx:
		for iz in nz:
			var x := (ix - (nx - 1) * 0.5) * ((w - 2.0) / nx)
			var z := (iz - (nz - 1) * 0.5) * ((d - 2.0) / nz)
			_inner.box(Vector3(1.4, 0.04, 0.6), Vector3(x, CEIL_H - 0.32, z), lamp)


# --- Apartemen: jendela asli --------------------------------------------

func _apartment_walls() -> void:
	var y0 := 1.0
	var y1 := 2.7
	var openings := {
		"back": [[-0.5, 2.0], [5.4, 1.6]],
		"left": [[-3.8, 1.6], [0.6, 1.4]],
		"right": [[-3.2, 1.8], [3.0, 1.8]],
	}
	for face in openings:
		_wall_with_openings(face, openings[face], y0, y1)


func _wall_with_openings(face: String, ops: Array, y0: float, y1: float) -> void:
	var t := WALL
	var u_min := -size.x * 0.5 if face == "back" else -size.z * 0.5 + t
	var u_max := size.x * 0.5 if face == "back" else size.z * 0.5 - t
	_face_piece(face, u_min, u_max, 0.0, y0)
	_face_piece(face, u_min, u_max, y1, size.y)
	var sorted := ops.duplicate()
	sorted.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var cur := u_min
	for op in sorted:
		var a: float = op[0] - op[1] * 0.5
		var b: float = op[0] + op[1] * 0.5
		if a > cur:
			_face_piece(face, cur, a, y0, y1)
		_window_opening(face, op[0], op[1], y0, y1)
		cur = b
	if cur < u_max:
		_face_piece(face, cur, u_max, y0, y1)


func _face_piece(face: String, u0: float, u1: float, ya: float, yb: float) -> void:
	var ln := u1 - u0
	var hh := yb - ya
	if ln <= 0.01 or hh <= 0.01:
		return
	var uc := (u0 + u1) * 0.5
	var yc := (ya + yb) * 0.5
	var t := WALL
	match face:
		"back":
			_wall(Vector3(ln, hh, t), Vector3(uc, yc, -size.z * 0.5 + t * 0.5))
		"left":
			_wall(Vector3(t, hh, ln), Vector3(-size.x * 0.5 + t * 0.5, yc, uc))
		_:
			_wall(Vector3(t, hh, ln), Vector3(size.x * 0.5 - t * 0.5, yc, uc))


func _window_opening(face: String, u: float, wd: float, y0: float, y1: float) -> void:
	var t := WALL
	var hh := y1 - y0
	var ym := (y0 + y1) * 0.5
	var mid := -t * 0.5
	_fbox(_glass, face, u, ym, mid, Vector3(wd, hh, 0.03), Mats.pane())
	_fbox(_vis, face, u, ym, mid, Vector3(0.05, hh, 0.06), _frame_mat)
	_fbox(_vis, face, u, ym, mid, Vector3(wd, 0.05, 0.06), _frame_mat)
	_fbox(_vis, face, u, y0 - 0.03, 0.0, Vector3(wd + 0.3, 0.06, t + 0.3), _trim_mat)
	_fbox(_vis, face, u, y1 + 0.04, mid, Vector3(wd + 0.14, 0.08, t + 0.04), _frame_mat)
	_fbox(_vis, face, u - wd * 0.5 - 0.02, ym, mid, Vector3(0.06, hh, t + 0.04), _frame_mat)
	_fbox(_vis, face, u + wd * 0.5 + 0.02, ym, mid, Vector3(0.06, hh, t + 0.04), _frame_mat)


# --- Penempatan di permukaan dinding ------------------------------------

func _face_yaw(face: String) -> float:
	match face:
		"front":
			return 0.0
		"back":
			return PI
		"left":
			return -PI * 0.5
	return PI * 0.5


## Titik pada dinding: u = koordinat dunia sepanjang dinding, out = jarak keluar dari
## permukaan luar (negatif = ke dalam dinding).
func _face_point(face: String, u: float, y: float, out: float) -> Vector3:
	var d := size.z * 0.5
	var w := size.x * 0.5
	match face:
		"front":
			return Vector3(u, y, d + out)
		"back":
			return Vector3(u, y, -d - out)
		"left":
			return Vector3(-w - out, y, u)
	return Vector3(w + out, y, u)


func _fbox(batch: MeshBatch, face: String, u: float, y: float, out: float,
		local_size: Vector3, mat: Material) -> void:
	batch.box(local_size, _face_point(face, u, y, out), mat, _face_yaw(face))


# --- Fasad ----------------------------------------------------------------

func _plinth() -> void:
	if enterable:
		_ring(0.5, 0.25, _dark_mat)
		_ring(0.3, CEIL_H + 0.15, _accent_mat)
	else:
		_vis.box(Vector3(size.x + 0.12, 0.5, size.z + 0.12), Vector3(0.0, 0.25, 0.0), _dark_mat)
		_vis.box(Vector3(size.x + 0.12, 0.3, size.z + 0.12), Vector3(0.0, CEIL_H + 0.15, 0.0), _accent_mat)


## Cincin tipis yang hanya mengelilingi dinding luar (agar interior tetap berongga).
func _ring(height: float, y: float, mat: Material) -> void:
	# Ujung dalam cincin berhenti di tengah dinding agar tidak sebidang (z-fighting) dengan permukaan dalam.
	var t := WALL * 0.5 + 0.06
	var w := size.x + 0.12
	var d := size.z + 0.12
	_vis.box(Vector3(w, height, t), Vector3(0.0, y, d * 0.5 - t * 0.5), mat)
	_vis.box(Vector3(w, height, t), Vector3(0.0, y, -d * 0.5 + t * 0.5), mat)
	_vis.box(Vector3(t, height, d - 2.0 * t), Vector3(w * 0.5 - t * 0.5, y, 0.0), mat)
	_vis.box(Vector3(t, height, d - 2.0 * t), Vector3(-w * 0.5 + t * 0.5, y, 0.0), mat)


func _roof() -> void:
	var w := size.x
	var d := size.z
	var h := size.y
	Geo.collider(self, Vector3(w, 0.3, d), Vector3(0.0, h + 0.15, 0.0))
	_vis.box(Vector3(w + 0.5, 0.3, d + 0.5), Vector3(0.0, h + 0.15, 0.0), _trim_mat)
	_vis.box(Vector3(w - 0.2, 0.04, d - 0.2), Vector3(0.0, h + 0.32, 0.0),
			Mats.pbr("gravel", Color(0.5, 0.5, 0.5), 3.0, 0.95))
	var ph := 0.9
	var pt := 0.25
	_vis.box(Vector3(w + 0.5, ph, pt), Vector3(0.0, h + 0.3 + ph * 0.5, d * 0.5 + 0.125), _trim_mat)
	_vis.box(Vector3(w + 0.5, ph, pt), Vector3(0.0, h + 0.3 + ph * 0.5, -d * 0.5 - 0.125), _trim_mat)
	_vis.box(Vector3(pt, ph, d + 0.5 - 2.0 * pt), Vector3(w * 0.5 + 0.125, h + 0.3 + ph * 0.5, 0.0), _trim_mat)
	_vis.box(Vector3(pt, ph, d + 0.5 - 2.0 * pt), Vector3(-w * 0.5 - 0.125, h + 0.3 + ph * 0.5, 0.0), _trim_mat)
	_rooftop()


func _window_cfg() -> Dictionary:
	match style:
		"apartment":
			return {"pitch": 3.2, "ww": 1.3, "wh": 1.6, "y0": 5.4, "step": 3.3, "mull": true}
		"office":
			return {"pitch": 2.4, "ww": 2.1, "wh": 2.3, "y0": 5.0, "step": 3.5, "ground": 1.0}
		"store":
			return {"pitch": 3.6, "ww": 2.2, "wh": 1.3, "y0": 5.2, "step": 3.6, "ground": 1.4}
		"warehouse":
			return {"pitch": 4.0, "ww": 3.0, "wh": 0.9, "y0": 6.4, "step": 3.0}
		"isp":
			return {"pitch": 3.0, "ww": 1.4, "wh": 1.5, "y0": 5.4, "step": 3.3, "ground": 1.4}
		"industrial":
			return {"pitch": 3.4, "ww": 1.2, "wh": 1.8, "y0": 5.0, "step": 3.5, "mull": true}
		"server":
			return {"pitch": 3.0, "ww": 0.9, "wh": 1.0, "y0": 5.2, "step": 3.0}
		"workshop":
			return {"pitch": 3.5, "ww": 1.8, "wh": 1.2, "y0": 5.0, "step": 3.0, "ground": 1.4}
		"residential":
			return {"pitch": 3.0, "ww": 1.2, "wh": 1.5, "y0": 1.3, "step": 3.2, "mull": true}
		"commercial":
			return {"pitch": 2.4, "ww": 2.2, "wh": 2.2, "y0": 1.0, "step": 3.6}
	return {}


func _facade_windows() -> void:
	var cfg := _window_cfg()
	if cfg.is_empty():
		return
	var lit := Geo.window_material()
	var dark := Mats.glass()
	for face in ["front", "back", "left", "right"]:
		var length := size.x if face == "front" or face == "back" else size.z
		var count := int((length - 3.2) / float(cfg["pitch"]))
		if count <= 0:
			continue
		var ys: Array[float] = []
		var y: float = cfg["y0"]
		while y + float(cfg["wh"]) < size.y - 0.6:
			ys.append(y)
			y += float(cfg["step"])
		if enterable and cfg.has("ground") and face != "front":
			ys.push_front(float(cfg["ground"]))
		for yy in ys:
			for i in count:
				var u := (i - (count - 1) * 0.5) * float(cfg["pitch"])
				var glass_mat: Material = lit if _rng.randf() < 0.3 else dark
				_window_unit(face, u, yy, float(cfg["ww"]), float(cfg["wh"]), glass_mat,
						cfg.get("mull", false))


func _window_unit(face: String, u: float, y: float, ww: float, wh: float,
		glass_mat: Material, mull: bool) -> void:
	var ym := y + wh * 0.5
	_fbox(_vis, face, u, ym, 0.05, Vector3(ww + 0.18, wh + 0.18, 0.10), _frame_mat)
	_fbox(_glass, face, u, ym, 0.11, Vector3(ww, wh, 0.04), glass_mat)
	_fbox(_vis, face, u, y - 0.08, 0.1, Vector3(ww + 0.34, 0.07, 0.22), _trim_mat)
	if mull:
		_fbox(_vis, face, u, ym, 0.14, Vector3(0.05, wh, 0.05), _frame_mat)
		_fbox(_vis, face, u, ym, 0.14, Vector3(ww, 0.05, 0.05), _frame_mat)


# --- Pintu masuk dan papan nama ------------------------------------------

func _entrance() -> void:
	var d := size.z
	var fz := d * 0.5
	var post := Mats.flat(Color(0.12, 0.13, 0.15), 0.4, 0.7)
	_vis.box(Vector3(0.14, DOOR_H, 0.5), Vector3(-DOOR_W * 0.5 - 0.07, DOOR_H * 0.5, fz - WALL * 0.5), post)
	_vis.box(Vector3(0.14, DOOR_H, 0.5), Vector3(DOOR_W * 0.5 + 0.07, DOOR_H * 0.5, fz - WALL * 0.5), post)
	_vis.box(Vector3(DOOR_W + 0.28, 0.14, 0.5), Vector3(0.0, DOOR_H + 0.07, fz - WALL * 0.5), post)
	# Kanopi dan tiang
	_vis.box(Vector3(DOOR_W + 1.8, 0.15, 1.6), Vector3(0.0, 2.75, fz + 0.8), _trim_mat)
	for sx in [-1.0, 1.0]:
		var cx: float = sx * (DOOR_W * 0.5 + 0.8)
		_vis.cylinder(0.09, 2.7, Vector3(cx, 1.35, fz + 1.4), post, 10)
		Geo.collider(self, Vector3(0.2, 2.7, 0.2), Vector3(cx, 1.35, fz + 1.4))
	_vis.box(Vector3(0.9, 0.05, 0.4), Vector3(0.0, 2.66, fz + 0.9), Geo.lamp_material())
	# Keset dan lampu dinding
	_vis.box(Vector3(1.6, 0.02, 0.9), Vector3(0.0, 0.03, fz + 0.6), Mats.pbr("fabric", Color(0.25, 0.25, 0.28), 1.0, 1.0))
	for sx in [-1.0, 1.0]:
		_vis.box(Vector3(0.14, 0.3, 0.14), Vector3(sx * (DOOR_W * 0.5 + 1.2), 2.2, fz + 0.1), Geo.lamp_material())


func _sign() -> void:
	var plaque_w := building_name.length() * 0.62 + 1.2
	_vis.box(Vector3(plaque_w, 0.95, 0.06), Vector3(0.0, 3.35, size.z * 0.5 + 0.03),
			Mats.flat(Color(0.05, 0.06, 0.09), 0.3, 0.4))
	_vis.box(Vector3(plaque_w + 0.1, 0.06, 0.08), Vector3(0.0, 3.35 + 0.5, size.z * 0.5 + 0.03), _accent_mat)
	var label := Label3D.new()
	label.text = building_name
	label.font_size = 100
	label.pixel_size = 0.0085
	label.outline_size = 12
	label.modulate = Color(1, 1, 1)
	label.outline_modulate = Color(0.05, 0.06, 0.09)
	label.double_sided = false
	label.position = Vector3(0.0, 3.35, size.z * 0.5 + 0.07)
	add_child(label)


# --- Atap -----------------------------------------------------------------

func _roof_slots() -> Array[Vector2]:
	var slots: Array[Vector2] = []
	var nx := maxi(int((size.x - 4.0) / 5.0), 1)
	var nz := maxi(int((size.z - 4.0) / 5.0), 1)
	for ix in nx:
		for iz in nz:
			slots.append(Vector2((ix - (nx - 1) * 0.5) * 5.0, (iz - (nz - 1) * 0.5) * 5.0))
	for i in range(slots.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp := slots[i]
		slots[i] = slots[j]
		slots[j] = tmp
	return slots


func _ac_unit(pos: Vector3, yaw: float) -> void:
	_vis.box(Vector3(1.8, 1.1, 1.2), pos + Vector3(0.0, 0.55, 0.0), _ac_mat, yaw)
	_vis.cylinder(0.42, 0.06, pos + Vector3(0.0, 1.13, 0.0), _fan_mat, 14)
	_vis.box(Vector3(1.9, 0.08, 1.3), pos + Vector3(0.0, 1.12, 0.0), _frame_mat, yaw)


func _rooftop() -> void:
	var y := size.y + 0.34
	var slots := _roof_slots()
	if slots.is_empty():
		return
	var s0 := slots.pop_back() as Vector2
	_vis.box(Vector3(3.0, 2.6, 3.0), Vector3(s0.x, y + 1.3, s0.y), _trim_mat)
	_vis.box(Vector3(1.0, 2.0, 0.08), Vector3(s0.x, y + 1.0, s0.y + 1.54), _frame_mat)
	var count := mini(slots.size(), 2 + int(size.x * size.z / 220.0))
	match style:
		"datacenter":
			for i in mini(slots.size(), 4):
				var s := slots[i]
				_vis.box(Vector3(4.0, 1.7, 2.2), Vector3(s.x, y + 0.85, s.y), Mats.flat(Color(0.7, 0.72, 0.75), 0.5, 0.5))
				for fx in [-1.0, 1.0]:
					_vis.cylinder(0.75, 0.08, Vector3(s.x + fx * 1.0, y + 1.74, s.y), _fan_mat, 16)
		"apartment", "residential":
			if not slots.is_empty():
				var s: Vector2 = slots[0]
				_vis.cylinder(1.3, 2.4, Vector3(s.x, y + 3.2, s.y), Mats.flat(Color(0.5, 0.42, 0.34), 0.8), 16)
				_vis.cone(0.0, 1.45, 0.7, Vector3(s.x, y + 4.75, s.y), _frame_mat, 16)
				for lx in [-1.0, 1.0]:
					for lz in [-1.0, 1.0]:
						_vis.box(Vector3(0.12, 2.0, 0.12), Vector3(s.x + lx * 0.9, y + 1.0, s.y + lz * 0.9), _frame_mat)
			for i in mini(count, 3):
				_ac_unit(Vector3(slots[i + 1].x if i + 1 < slots.size() else 0.0, y, slots[i + 1].y if i + 1 < slots.size() else 0.0), 0.0)
		"industrial":
			_vis.cylinder(1.2, 14.0, Vector3(size.x * 0.5 - 3.0, y + 7.0, -size.z * 0.5 + 3.0), Mats.pbr("brick", Color(0.9, 0.85, 0.8), 3.0, 0.9), 16)
			for bi in 3:
				_vis.cylinder(1.28, 0.3, Vector3(size.x * 0.5 - 3.0, y + 4.0 + bi * 4.0, -size.z * 0.5 + 3.0), _frame_mat, 16)
			for i in mini(count, 2):
				_ac_unit(Vector3(slots[i].x, y, slots[i].y), 0.0)
		"isp":
			var mx := -size.x * 0.5 + 3.0
			var mz := -size.z * 0.5 + 3.0
			_vis.cylinder(0.09, 14.0, Vector3(mx, y + 7.0, mz), Mats.flat(Color(0.8, 0.8, 0.82), 0.4, 0.7), 8)
			for bi in 4:
				_vis.box(Vector3(1.4 - bi * 0.25, 0.06, 0.06), Vector3(mx, y + 3.0 + bi * 3.0, mz), _frame_mat)
			_vis.cylinder(0.9, 0.12, Vector3(mx + 0.9, y + 8.5, mz + 0.5), _ac_mat, 20, Vector3(PI * 0.5 - 0.5, 0.0, 0.0))
			_vis.sphere(0.14, Vector3(mx, y + 14.1, mz), Mats.emissive(Color(1.0, 0.15, 0.1), 3.0), 8, 4)
			for i in mini(count, 2):
				_ac_unit(Vector3(slots[i].x, y, slots[i].y), 0.0)
		_:
			for i in count:
				_ac_unit(Vector3(slots[i].x, y, slots[i].y), 0.0 if i % 2 == 0 else PI * 0.5)


# --- Detail per gaya ------------------------------------------------------

func _style_details() -> void:
	var w := size.x
	var d := size.z
	var h := size.y
	match style:
		"apartment":
			_balconies()
		"store", "workshop":
			_storefront()
		"warehouse":
			_dock_doors()
		"datacenter":
			_louvers_and_generators()
		"industrial":
			_pipes()
		"office":
			for fx in range(-int(w / 6.0), int(w / 6.0) + 1):
				_vis.box(Vector3(0.3, h - CEIL_H - 0.4, 0.3), Vector3(fx * 6.0, CEIL_H + (h - CEIL_H) * 0.5, d * 0.5 + 0.15), _trim_mat)
		"isp":
			for sx in [-1.0, 1.0]:
				_vis.box(Vector3(0.6, h, 0.6), Vector3(sx * (w * 0.5 + 0.05), h * 0.5, d * 0.5 + 0.05), _accent_mat)
		"server":
			for i in 3:
				_ac_unit_wall(Vector3(-w * 0.5 + 3.0 + i * 5.5, 0.0, -d * 0.5))
	if style != "datacenter" and style != "server":
		return
	# Pita neon aksen pada gedung teknologi
	_vis.box(Vector3(w - 2.0, 0.1, 0.1), Vector3(0.0, 4.6, d * 0.5 + 0.06), Mats.emissive(accent, 2.5))


func _ac_unit_wall(pos: Vector3) -> void:
	_vis.box(Vector3(1.4, 0.9, 0.6), pos + Vector3(0.0, 1.0, -0.3), _ac_mat)
	_vis.cylinder(0.32, 0.05, pos + Vector3(0.0, 1.0, -0.62), _fan_mat, 12, Vector3(PI * 0.5, 0.0, 0.0))


func _balconies() -> void:
	var w := size.x
	var d := size.z
	var rail := Mats.flat(Color(0.15, 0.16, 0.18), 0.4, 0.7)
	var planter := Mats.pbr("leaf", Color(0.8, 1.0, 0.8), 1.0, 0.9)
	var yb := 5.0
	while yb + 2.0 < size.y:
		for u in [-w * 0.25, w * 0.25]:
			var base := Vector3(u, yb, d * 0.5 + 0.65)
			_vis.box(Vector3(3.0, 0.16, 1.3), base, _trim_mat)
			_vis.box(Vector3(3.0, 0.05, 0.05), base + Vector3(0.0, 1.0, 0.6), rail)
			for k in 7:
				_vis.box(Vector3(0.04, 0.95, 0.04), base + Vector3(-1.45 + k * 0.483, 0.55, 0.6), rail)
			_vis.box(Vector3(0.05, 1.0, 1.3), base + Vector3(-1.5, 0.55, 0.0), rail)
			_vis.box(Vector3(0.05, 1.0, 1.3), base + Vector3(1.5, 0.55, 0.0), rail)
			_vis.box(Vector3(0.7, 0.35, 0.3), base + Vector3(-0.9, 0.3, 0.2), Mats.flat(Color(0.5, 0.35, 0.25), 0.9))
			_vis.sphere(0.32, base + Vector3(-0.9, 0.62, 0.2), planter, 8, 5)
		yb += 3.3


func _storefront() -> void:
	var w := size.x
	var d := size.z
	var seg := (w - DOOR_W) * 0.5
	var lit := Geo.window_material()
	var glass_w := seg - 2.4
	for sx in [-1.0, 1.0]:
		var cx: float = sx * (DOOR_W * 0.5 + 1.2 + glass_w * 0.5)
		_fbox(_vis, "front", cx, 1.5, 0.05, Vector3(glass_w + 0.2, 2.3, 0.1), _frame_mat)
		_fbox(_glass, "front", cx, 1.5, 0.11, Vector3(glass_w, 2.2, 0.04), lit)
		_fbox(_vis, "front", cx, 1.5, 0.14, Vector3(0.06, 2.2, 0.05), _frame_mat)
		_fbox(_vis, "front", cx, 0.45, 0.1, Vector3(glass_w + 0.4, 0.1, 0.25), _trim_mat)
		# Markis miring
		_vis.box_rot(Vector3(glass_w + 0.6, 0.08, 1.4), Vector3(cx, 2.72, d * 0.5 + 0.65), _accent_mat, Vector3(0.2, 0.0, 0.0))
	# Peti kayu di depan toko
	var wood := Mats.pbr("wood", Color(0.9, 0.85, 0.8), 1.0, 0.8)
	var crate_pos := [Vector3(-w * 0.5 + 2.2, 0.0, d * 0.5 + 0.7), Vector3(w * 0.5 - 2.2, 0.0, d * 0.5 + 0.7)]
	for p in crate_pos:
		_vis.box(Vector3(0.9, 0.7, 0.9), p + Vector3(0.0, 0.35, 0.0), wood, 0.2)
		_vis.box(Vector3(0.8, 0.6, 0.8), p + Vector3(0.1, 1.0, 0.0), wood, -0.3)
		Geo.collider(self, Vector3(0.95, 1.3, 0.95), p + Vector3(0.0, 0.65, 0.0))


func _dock_doors() -> void:
	var w := size.x
	var d := size.z
	var shutter := Mats.pbr("metal", Color(0.9, 0.5, 0.2), 2.0, 0.5, 0.5)
	for sx in [-1.0, 1.0]:
		var cx: float = sx * (w * 0.25 + 2.0)
		_fbox(_vis, "front", cx, 1.8, 0.05, Vector3(3.6, 3.6, 0.1), _frame_mat)
		_fbox(_vis, "front", cx, 1.8, 0.12, Vector3(3.3, 3.4, 0.06), shutter)
		for k in 11:
			_fbox(_vis, "front", cx, 0.35 + k * 0.3, 0.17, Vector3(3.3, 0.04, 0.04), _frame_mat)
		_vis.box(Vector3(3.8, 1.0, 0.5), Vector3(cx, 0.5, d * 0.5 + 0.3), _dark_mat)
		Geo.collider(self, Vector3(3.8, 1.0, 0.5), Vector3(cx, 0.5, d * 0.5 + 0.3))
		for bx in [-1.4, 1.4]:
			_vis.cylinder(0.14, 1.0, Vector3(cx + bx, 0.5, d * 0.5 + 1.2), Mats.flat(Color(0.95, 0.8, 0.1), 0.6), 10)
			Geo.collider(self, Vector3(0.3, 1.0, 0.3), Vector3(cx + bx, 0.5, d * 0.5 + 1.2))


func _louvers_and_generators() -> void:
	var w := size.x
	var d := size.z
	var slat := Mats.flat(Color(0.12, 0.13, 0.15), 0.5, 0.6)
	for face in ["left", "right"]:
		for pz in [-d * 0.25, d * 0.25]:
			_fbox(_vis, face, pz, 4.8, 0.04, Vector3(5.0, 3.0, 0.08), Mats.flat(Color(0.05, 0.05, 0.06), 0.8))
			for k in 9:
				_fbox(_vis, face, pz, 3.5 + k * 0.32, 0.12, Vector3(4.8, 0.06, 0.22), slat)
	for gz in [-d * 0.2, d * 0.2]:
		var gp := Vector3(w * 0.5 + 1.6, 0.0, gz)
		_vis.box(Vector3(2.4, 1.6, 1.4), gp + Vector3(0.0, 0.8, 0.0), Mats.flat(Color(0.9, 0.75, 0.1), 0.5, 0.3))
		_vis.cylinder(0.14, 2.4, gp + Vector3(0.8, 2.6, 0.0), _frame_mat, 10)
		Geo.collider(self, Vector3(2.4, 1.6, 1.4), gp + Vector3(0.0, 0.8, 0.0))


func _pipes() -> void:
	var pipe := Mats.flat(Color(0.55, 0.57, 0.6), 0.4, 0.8)
	for py in [3.0, 3.7]:
		_vis.cylinder(0.12, size.z - 6.0, Vector3(size.x * 0.5 + 0.2, py, 0.0), pipe, 10, Vector3(PI * 0.5, 0.0, 0.0))
	for pz in range(-int(size.z / 2.0) + 3, int(size.z / 2.0) - 2, 5):
		_vis.box(Vector3(0.25, 1.0, 0.1), Vector3(size.x * 0.5 + 0.1, 3.35, float(pz)), _frame_mat)
