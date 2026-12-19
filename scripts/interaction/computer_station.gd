class_name ComputerStation
extends Node3D
## Meja komputer interaktif: meja kayu, monitor, keyboard, mouse, tower PC ber-RGB,
## lampu meja, kursi kantor. Origin = tengah meja di lantai; pemain duduk di `seat`
## (menghadap -Z).

signal use_requested(station: ComputerStation)

var pc: PCState
var seat: Node3D
var _screen_mat: StandardMaterial3D
var _led_mat: StandardMaterial3D
var _rgb_mat: StandardMaterial3D


func build() -> void:
	var v := MeshBatch.new()
	var wood := Mats.pbr("wood", Color(1.2, 1.12, 1.0), 1.5, 0.55)
	var metal := Mats.flat(Color(0.7, 0.72, 0.75), 0.35, 0.8)
	var black := Mats.flat(Color(0.06, 0.07, 0.08), 0.35, 0.35)
	var grey := Mats.flat(Color(0.18, 0.19, 0.22), 0.5, 0.2)
	var fabric := Mats.pbr("fabric", Color(0.25, 0.27, 0.32), 1.0, 0.95)

	# Meja: papan, kaki logam, laci
	v.box(Vector3(2.2, 0.05, 0.9), Vector3(0.0, 0.725, 0.0), wood)
	for sx in [-1.0, 1.0]:
		v.box(Vector3(0.05, 0.7, 0.8), Vector3(sx * 1.05, 0.35, 0.0), metal)
	v.box(Vector3(0.55, 0.58, 0.78), Vector3(0.72, 0.4, 0.0), wood)
	for k in 3:
		v.box(Vector3(0.5, 0.17, 0.02), Vector3(0.72, 0.18 + k * 0.19, 0.4), Mats.pbr("wood", Color(1.0, 0.95, 0.9), 1.5, 0.5))
		v.box(Vector3(0.18, 0.02, 0.03), Vector3(0.72, 0.18 + k * 0.19, 0.42), metal)
	Geo.collider(self, Vector3(2.2, 0.75, 0.9), Vector3(0.0, 0.375, 0.0))

	# Monitor tipis + penyangga
	v.box(Vector3(0.94, 0.55, 0.035), Vector3(0.0, 1.17, -0.2), black)
	v.box(Vector3(0.07, 0.3, 0.05), Vector3(0.0, 0.9, -0.22), metal)
	v.box(Vector3(0.32, 0.015, 0.2), Vector3(0.0, 0.76, -0.18), metal)
	_screen_mat = StandardMaterial3D.new()
	_screen_mat.albedo_color = Color(0.01, 0.01, 0.015)
	_screen_mat.emission_enabled = true
	_screen_mat.emission = Color(0.25, 0.55, 0.95)
	_screen_mat.emission_energy_multiplier = 0.0
	v.box(Vector3(0.88, 0.5, 0.01), Vector3(0.0, 1.17, -0.18), _screen_mat)

	# Keyboard (dengan tuts) dan mouse
	v.box(Vector3(0.46, 0.02, 0.16), Vector3(-0.05, 0.76, 0.2), black)
	for r in 4:
		for c in 13:
			v.box(Vector3(0.027, 0.012, 0.027), Vector3(-0.05 - 0.2 + c * 0.033, 0.776, 0.15 + r * 0.032), grey)
	v.box(Vector3(0.07, 0.025, 0.11), Vector3(0.36, 0.7575, 0.2), black)
	v.box(Vector3(0.3, 0.004, 0.25), Vector3(0.36, 0.7515, 0.2), Mats.flat(Color(0.1, 0.12, 0.16), 0.9))

	# Lampu meja
	v.cylinder(0.09, 0.03, Vector3(-0.85, 0.765, -0.1), black, 14)
	v.box_rot(Vector3(0.025, 0.42, 0.025), Vector3(-0.85, 0.97, -0.1), black, Vector3(0.0, 0.0, 0.25))
	v.box_rot(Vector3(0.025, 0.3, 0.025), Vector3(-0.78, 1.17, -0.1), black, Vector3(0.0, 0.0, -0.9))
	v.cone(0.02, 0.11, 0.12, Vector3(-0.64, 1.2, -0.1), black, 14)
	v.sphere(0.035, Vector3(-0.64, 1.14, -0.1), Mats.emissive(Color(1.0, 0.85, 0.6), 3.0), 8, 4)
	# Mug, buku catatan, tanaman kecil
	v.cylinder(0.04, 0.09, Vector3(0.95, 0.795, 0.15), Mats.flat(Color(0.9, 0.9, 0.9), 0.5), 12)
	v.box(Vector3(0.22, 0.02, 0.3), Vector3(-0.5, 0.76, 0.1), Mats.flat(Color(0.15, 0.3, 0.5), 0.8), 0.3)
	v.cylinder(0.06, 0.1, Vector3(-1.0, 0.8, 0.25), Mats.pbr("concrete", Color(1, 1, 1), 1.0), 10)
	v.sphere(0.09, Vector3(-1.0, 0.92, 0.25), Mats.pbr("leaf", Color(0.9, 1.0, 0.9), 1.0), 8, 5)

	# Tower PC di lantai: kaca samping, kipas, strip RGB
	v.box(Vector3(0.22, 0.46, 0.46), Vector3(1.45, 0.23, 0.0), black)
	v.box(Vector3(0.01, 0.4, 0.4), Vector3(1.34, 0.23, 0.0), Mats.glass(Color(0.08, 0.1, 0.14)))
	_rgb_mat = StandardMaterial3D.new()
	_rgb_mat.albedo_color = Color(0.1, 0.1, 0.1)
	_rgb_mat.emission_enabled = true
	_rgb_mat.emission = Color(0.2, 0.8, 1.0)
	_rgb_mat.emission_energy_multiplier = 0.0
	v.box(Vector3(0.012, 0.34, 0.02), Vector3(1.337, 0.23, -0.15), _rgb_mat)
	for fy in [0.12, 0.3]:
		v.cylinder(0.07, 0.012, Vector3(1.337, fy, 0.05), _rgb_mat, 16, Vector3(0.0, 0.0, PI * 0.5))
	_led_mat = StandardMaterial3D.new()
	_led_mat.albedo_color = Color(0.1, 0.1, 0.1)
	_led_mat.emission_enabled = true
	_led_mat.emission = Color(0.2, 1.0, 0.5)
	_led_mat.emission_energy_multiplier = 0.0
	v.box(Vector3(0.025, 0.025, 0.01), Vector3(1.45, 0.4, 0.235), _led_mat)
	Geo.collider(self, Vector3(0.24, 0.46, 0.48), Vector3(1.45, 0.23, 0.0))

	# Kursi kantor (tanpa tabrakan)
	var cz := 0.85
	v.box(Vector3(0.52, 0.07, 0.5), Vector3(0.0, 0.5, cz), fabric)
	v.box(Vector3(0.5, 0.6, 0.07), Vector3(0.0, 0.85, cz + 0.27), fabric)
	v.cylinder(0.035, 0.38, Vector3(0.0, 0.29, cz), metal, 10)
	for i in 5:
		var a := TAU * i / 5.0
		var dir := Vector3(sin(a), 0.0, cos(a))
		v.box_rot(Vector3(0.05, 0.03, 0.3), Vector3(dir.x * 0.15, 0.07, cz + dir.z * 0.15), black, Vector3(0.0, a, 0.0))
		v.cylinder(0.03, 0.03, Vector3(dir.x * 0.29, 0.03, cz + dir.z * 0.29), black, 8)
	for sx in [-1.0, 1.0]:
		v.box(Vector3(0.04, 0.2, 0.04), Vector3(sx * 0.27, 0.62, cz), black)
		v.box(Vector3(0.06, 0.03, 0.26), Vector3(sx * 0.27, 0.73, cz), black)
	v.instance(self)

	# Pemicu interaksi menutupi area monitor dan keyboard.
	InteractProxy.create(self, self, Vector3(1.3, 0.9, 0.6), Vector3(0.0, 1.2, 0.0))
	seat = Node3D.new()
	seat.position = Vector3(0.0, 0.0, 0.85)
	add_child(seat)


func get_prompt() -> String:
	if pc == null:
		return ""
	return "Gunakan komputer" if pc.powered else "Nyalakan komputer"


func interact(_player: Node) -> void:
	use_requested.emit(self)


func set_powered(on: bool) -> void:
	_screen_mat.emission_energy_multiplier = 1.3 if on else 0.0
	_screen_mat.albedo_color = Color(0.03, 0.08, 0.14) if on else Color(0.01, 0.01, 0.015)
	_led_mat.emission_energy_multiplier = 2.0 if on else 0.0
	_rgb_mat.emission_energy_multiplier = 2.5 if on else 0.0
