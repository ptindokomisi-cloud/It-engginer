class_name Building
extends Node3D
## Gedung prosedural. Origin = tengah dasar gedung, sisi depan menghadap +Z.
## Gedung yang bisa dimasuki berupa cangkang berongga dengan pintu fungsional.

const WALL := 0.4
const DOOR_W := 1.8
const DOOR_H := 2.5
const CEIL_H := 4.2

var door: Door = null


func build(p_name: String, size: Vector3, wall_color: Color, accent: Color,
		enterable: bool) -> void:
	name = p_name.replace(" ", "")
	var wall := Geo.mat(wall_color, 0.9)
	var trim := Geo.mat(accent, 0.45, 0.25)
	if enterable:
		_build_shell(size, wall)
	else:
		Geo.box(self, size, Vector3(0.0, size.y * 0.5, 0.0), wall)
	# Pita aksen di atas lantai dasar dan penutup atap.
	Geo.box(self, Vector3(size.x + 0.12, 0.3, size.z + 0.12),
			Vector3(0.0, CEIL_H + 0.15, 0.0), trim, false)
	Geo.box(self, Vector3(size.x + 0.4, 0.35, size.z + 0.4),
			Vector3(0.0, size.y + 0.175, 0.0), trim)
	_add_windows(size, enterable)
	_add_sign(p_name, size)


func _build_shell(size: Vector3, wall: Material) -> void:
	var w := size.x
	var h := size.y
	var d := size.z
	var t := WALL
	Geo.box(self, Vector3(w, h, t), Vector3(0.0, h * 0.5, -d * 0.5 + t * 0.5), wall)
	Geo.box(self, Vector3(t, h, d - 2.0 * t), Vector3(-w * 0.5 + t * 0.5, h * 0.5, 0.0), wall)
	Geo.box(self, Vector3(t, h, d - 2.0 * t), Vector3(w * 0.5 - t * 0.5, h * 0.5, 0.0), wall)
	# Dinding depan dengan celah pintu di tengah.
	var seg := (w - DOOR_W) * 0.5
	var fz := d * 0.5 - t * 0.5
	Geo.box(self, Vector3(seg, h, t), Vector3(-(DOOR_W * 0.5 + seg * 0.5), h * 0.5, fz), wall)
	Geo.box(self, Vector3(seg, h, t), Vector3(DOOR_W * 0.5 + seg * 0.5, h * 0.5, fz), wall)
	Geo.box(self, Vector3(DOOR_W, h - DOOR_H, t),
			Vector3(0.0, DOOR_H + (h - DOOR_H) * 0.5, fz), wall)
	# Lantai dan plafon interior (visual), serta atap.
	Geo.box(self, Vector3(w - 2.0 * t, 0.01, d - 2.0 * t), Vector3(0.0, 0.01, 0.0),
			Geo.mat(Color(0.78, 0.78, 0.8), 0.55), false)
	Geo.box(self, Vector3(w - 2.0 * t, 0.3, d - 2.0 * t), Vector3(0.0, CEIL_H - 0.15, 0.0),
			Geo.mat(Color(0.92, 0.92, 0.94), 0.9), false)
	# Lampu interior.
	var light := OmniLight3D.new()
	light.position = Vector3(0.0, CEIL_H - 0.7, 0.0)
	light.omni_range = maxf(w, d) * 0.8
	light.light_energy = 1.4
	light.shadow_enabled = false
	add_child(light)
	# Pintu.
	door = Door.new()
	door.position = Vector3(-DOOR_W * 0.5 + 0.02, 0.0, fz)
	add_child(door)
	door.build(DOOR_W - 0.04, DOOR_H - 0.03)
	# Pemicu tetap di ambang pintu: pintu terbuka tetap bisa ditutup.
	InteractProxy.create(self, door, Vector3(DOOR_W, DOOR_H, 0.5), Vector3(0.0, DOOR_H * 0.5, fz))


func _add_windows(size: Vector3, enterable: bool) -> void:
	var glass := Geo.window_material()
	var y := 1.5
	while y + 1.4 < size.y - 0.6:
		var ground := y < CEIL_H
		Geo.box(self, Vector3(size.x - 4.0, 1.4, 0.06),
				Vector3(0.0, y + 0.7, -size.z * 0.5 - 0.03), glass, false)
		for sx in [-1.0, 1.0]:
			Geo.box(self, Vector3(0.06, 1.4, size.z - 4.0),
					Vector3(sx * (size.x * 0.5 + 0.03), y + 0.7, 0.0), glass, false)
		# Lantai dasar sisi depan dilewati pada gedung berpintu (ada papan nama).
		if not (ground and enterable):
			Geo.box(self, Vector3(size.x - 4.0, 1.4, 0.06),
					Vector3(0.0, y + 0.7, size.z * 0.5 + 0.03), glass, false)
		y += 3.6


func _add_sign(p_name: String, size: Vector3) -> void:
	var plaque_w := p_name.length() * 0.62 + 1.2
	Geo.box(self, Vector3(plaque_w, 0.95, 0.05), Vector3(0.0, 3.35, size.z * 0.5 + 0.025),
			Geo.mat(Color(0.05, 0.06, 0.09), 0.6), false)
	var label := Label3D.new()
	label.text = p_name
	label.font_size = 100
	label.pixel_size = 0.0085
	label.outline_size = 12
	label.modulate = Color(1, 1, 1)
	label.outline_modulate = Color(0.05, 0.06, 0.09)
	label.double_sided = false
	label.position = Vector3(0.0, 3.35, size.z * 0.5 + 0.06)
	add_child(label)
