class_name ApartmentInterior
extends RefCounted
## Perabot apartemen pemain (lantai dasar), digabung lewat MeshBatch.
## Ruang dalam (gedung 16 x 14): x -7.6..7.6, z -6.6..6.6; pintu di tengah dinding depan (+Z).

var v := MeshBatch.new()
var b: Building

var wood_l: Material
var wood_d: Material
var cream: Material
var blue: Material
var grey_f: Material
var white: Material
var metal: Material
var black: Material
var leaf: Material
var pot: Material
var stone: Material
var lamp_warm: Material


static func furnish(building: Building) -> ComputerStation:
	var f := ApartmentInterior.new()
	return f._run(building)


func _run(building: Building) -> ComputerStation:
	b = building
	wood_l = Mats.pbr("wood", Color(1.9, 1.7, 1.45), 1.5, 0.55)
	wood_d = Mats.pbr("wood", Color(1.0, 0.85, 0.75), 1.5, 0.55)
	cream = Mats.pbr("fabric", Color(0.9, 0.86, 0.78), 1.0, 0.95)
	blue = Mats.pbr("fabric", Color(0.28, 0.4, 0.58), 1.0, 0.95)
	grey_f = Mats.pbr("fabric", Color(0.45, 0.46, 0.5), 1.0, 0.95)
	white = Mats.flat(Color(0.9, 0.9, 0.92), 0.4, 0.1)
	metal = Mats.flat(Color(0.72, 0.74, 0.78), 0.3, 0.85)
	black = Mats.flat(Color(0.07, 0.08, 0.09), 0.4, 0.3)
	leaf = Mats.pbr("leaf", Color(0.85, 1.0, 0.85), 1.0, 0.9)
	pot = Mats.pbr("concrete", Color(0.9, 0.85, 0.8), 1.0, 0.9)
	stone = Mats.pbr("concrete", Color(1.25, 1.25, 1.3), 2.0, 0.35)
	lamp_warm = Mats.emissive(Color(1.0, 0.85, 0.6), 3.0)

	var station := ComputerStation.new()
	station.position = Vector3(-5.0, 0.0, -6.15)
	b.add_child(station)
	station.build()

	_bed()
	_wardrobe()
	_bookshelf()
	_kitchen()
	_living()
	_dining()
	_entry()
	_decor()
	v.instance(b)
	return station


# --- Helper --------------------------------------------------------------

func _box(size: Vector3, pos: Vector3, mat: Material, solid := false, yaw := 0.0) -> void:
	v.box(size, pos, mat, yaw)
	if solid:
		Geo.collider(b, size, pos, 1, yaw)


func _plant(pos: Vector3, scale := 1.0) -> void:
	v.cylinder(0.26 * scale, 0.45 * scale, pos + Vector3(0.0, 0.225 * scale, 0.0), pot, 14)
	v.cylinder(0.04 * scale, 0.5 * scale, pos + Vector3(0.0, 0.7 * scale, 0.0), Mats.pbr("bark", Color(1, 1, 1), 1.0), 6)
	for i in 7:
		var a := TAU * i / 7.0
		var r := 0.28 * scale
		v.sphere(0.2 * scale, pos + Vector3(cos(a) * r, (0.95 + 0.12 * (i % 3)) * scale, sin(a) * r), leaf, 8, 5)
	v.sphere(0.3 * scale, pos + Vector3(0.0, 1.15 * scale, 0.0), leaf, 8, 5)
	Geo.collider(b, Vector3(0.55, 0.5, 0.55) * scale, pos + Vector3(0.0, 0.25 * scale, 0.0))


# --- Perabot ---------------------------------------------------------------

func _bed() -> void:
	var cx := 5.4
	var cz := -5.4
	_box(Vector3(2.1, 0.32, 2.3), Vector3(cx, 0.16, cz), wood_d, true)
	_box(Vector3(2.1, 1.0, 0.08), Vector3(cx, 0.5, -6.55), wood_d)
	_box(Vector3(1.95, 0.22, 2.15), Vector3(cx, 0.43, cz), white)
	_box(Vector3(1.98, 0.12, 1.45), Vector3(cx, 0.6, cz + 0.35), blue)
	_box(Vector3(1.98, 0.04, 0.3), Vector3(cx, 0.68, cz - 0.38), Mats.pbr("fabric", Color(0.5, 0.6, 0.75), 1.0, 0.95))
	for px in [-0.5, 0.5]:
		v.box_rot(Vector3(0.7, 0.14, 0.38), Vector3(cx + px, 0.62, -6.1), white, Vector3(-0.15, px * 0.2, 0.0))
	# Nakas + lampu
	for nx in [cx - 1.7, cx + 1.7]:
		_box(Vector3(0.5, 0.5, 0.45), Vector3(nx, 0.25, -6.3), wood_l, true)
		_box(Vector3(0.44, 0.02, 0.02), Vector3(nx, 0.3, -6.07), black)
		v.cylinder(0.06, 0.04, Vector3(nx, 0.52, -6.3), black, 10)
		v.cone(0.08, 0.16, 0.2, Vector3(nx, 0.7, -6.3), lamp_warm, 12)
	# Karpet samping tempat tidur
	_box(Vector3(2.8, 0.02, 1.4), Vector3(cx, 0.04, -3.6), grey_f)


func _wardrobe() -> void:
	var x := 7.3
	var z := 5.2
	_box(Vector3(0.6, 2.3, 1.7), Vector3(x, 1.15, z), wood_d, true)
	for dz in [-0.42, 0.42]:
		_box(Vector3(0.02, 2.1, 0.82), Vector3(x - 0.31, 1.15, z + dz), wood_l)
		_box(Vector3(0.03, 0.25, 0.03), Vector3(x - 0.33, 1.1, z + dz * 0.15), metal)


func _bookshelf() -> void:
	var x := -7.35
	var z := -2.0
	_box(Vector3(0.36, 2.0, 1.6), Vector3(x, 1.0, z), wood_d, true)
	for k in 5:
		_box(Vector3(0.34, 0.04, 1.5), Vector3(x + 0.03, 0.25 + k * 0.4, z), wood_l)
	var colors := [Color(0.8, 0.25, 0.25), Color(0.25, 0.5, 0.8), Color(0.9, 0.75, 0.25),
			Color(0.3, 0.65, 0.4), Color(0.6, 0.35, 0.7), Color(0.9, 0.9, 0.85)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for k in 4:
		var zz := z - 0.7
		while zz < z + 0.62:
			var bw := rng.randf_range(0.04, 0.09)
			var bh := rng.randf_range(0.22, 0.34)
			_box(Vector3(0.22, bh, bw), Vector3(x + 0.05, 0.27 + k * 0.4 + bh * 0.5, zz + bw * 0.5),
					Mats.flat(colors[rng.randi_range(0, colors.size() - 1)], 0.7))
			zz += bw + 0.012


func _kitchen() -> void:
	var x := -7.3
	var z0 := -1.0
	var z1 := 3.2
	var zc := (z0 + z1) * 0.5
	var ln := z1 - z0
	_box(Vector3(0.6, 0.86, ln), Vector3(x, 0.43, zc), white, true)
	_box(Vector3(0.66, 0.05, ln + 0.04), Vector3(x + 0.02, 0.885, zc), stone)
	var z := z0 + 0.45
	while z < z1 - 0.2:
		_box(Vector3(0.02, 0.7, 0.62), Vector3(x + 0.31, 0.43, z + 0.0), Mats.flat(Color(0.8, 0.82, 0.86), 0.5))
		_box(Vector3(0.03, 0.03, 0.2), Vector3(x + 0.33, 0.7, z + 0.2), metal)
		z += 0.7
	# Wastafel dan keran (di bawah jendela z=0.6)
	_box(Vector3(0.5, 0.04, 0.7), Vector3(x + 0.02, 0.9, 0.6), black)
	v.cylinder(0.025, 0.3, Vector3(x - 0.2, 1.05, 0.6), metal, 8)
	v.box_rot(Vector3(0.02, 0.02, 0.2), Vector3(x - 0.1, 1.2, 0.6), metal, Vector3(0.0, PI * 0.5, 0.0))
	# Kompor
	for dx in [-0.12, 0.12]:
		for dz in [-0.14, 0.14]:
			v.cylinder(0.09, 0.015, Vector3(x + dx, 0.925, 2.3 + dz), black, 14)
	# Lemari atas + kap
	_box(Vector3(0.36, 0.7, 1.5), Vector3(x + 0.12, 1.95, 2.4), white)
	_box(Vector3(0.02, 0.6, 1.45), Vector3(x + 0.31, 1.95, 2.4), Mats.flat(Color(0.8, 0.82, 0.86), 0.5))
	# Kulkas
	_box(Vector3(0.72, 1.85, 0.72), Vector3(-7.22, 0.925, 4.4), metal, true)
	_box(Vector3(0.02, 0.03, 0.72), Vector3(-6.85, 1.2, 4.4), black)
	_box(Vector3(0.03, 0.5, 0.03), Vector3(-6.84, 1.45, 4.1), black)
	_box(Vector3(0.03, 0.9, 0.03), Vector3(-6.84, 0.7, 4.1), black)
	# Ketel dan talenan
	v.cylinder(0.08, 0.16, Vector3(x, 1.0, 1.4), metal, 12)
	_box(Vector3(0.3, 0.02, 0.4), Vector3(x, 0.92, -0.4), wood_l)


func _living() -> void:
	# Karpet, sofa (menghadap +X), meja kopi, TV
	_box(Vector3(3.8, 0.02, 2.8), Vector3(4.0, 0.04, -0.2), Mats.pbr("fabric", Color(0.6, 0.28, 0.3), 1.2, 0.95))
	_box(Vector3(0.95, 0.42, 2.3), Vector3(2.3, 0.21, -0.2), blue, true)
	_box(Vector3(0.28, 0.62, 2.3), Vector3(1.9, 0.62, -0.2), blue)
	for dz in [-0.75, 0.0, 0.75]:
		_box(Vector3(0.6, 0.14, 0.7), Vector3(2.45, 0.5, -0.2 + dz), Mats.pbr("fabric", Color(0.33, 0.46, 0.66), 1.0, 0.95))
	for dz in [-1.1, 1.1]:
		_box(Vector3(0.9, 0.2, 0.2), Vector3(2.3, 0.52, -0.2 + dz), Mats.pbr("fabric", Color(0.24, 0.34, 0.5), 1.0, 0.95))
	_box(Vector3(0.7, 0.4, 1.2), Vector3(4.2, 0.2, -0.2), wood_l, true)
	_box(Vector3(0.74, 0.03, 1.24), Vector3(4.2, 0.42, -0.2), Mats.glass(Color(0.2, 0.25, 0.3)))
	v.cylinder(0.05, 0.14, Vector3(4.2, 0.5, -0.45), Mats.flat(Color(0.8, 0.3, 0.3), 0.5), 10)
	# TV di dinding kanan + lemari TV
	_box(Vector3(0.45, 0.5, 1.9), Vector3(7.3, 0.25, -0.2), wood_d, true)
	_box(Vector3(0.05, 0.85, 1.5), Vector3(7.5, 1.35, -0.2), black)
	_box(Vector3(0.01, 0.78, 1.42), Vector3(7.47, 1.35, -0.2), Mats.glass(Color(0.04, 0.05, 0.07)))
	# Lampu lantai
	v.cylinder(0.14, 0.03, Vector3(2.3, 0.015, -1.9), black, 12)
	v.cylinder(0.015, 1.5, Vector3(2.3, 0.78, -1.9), black, 6)
	v.cone(0.12, 0.24, 0.3, Vector3(2.3, 1.62, -1.9), lamp_warm, 14)
	_box(Vector3(0.4, 0.45, 0.4), Vector3(2.3, 0.225, -1.9), wood_l, false)


func _dining() -> void:
	var tx := -3.8
	var tz := 3.0
	v.cylinder(0.6, 0.04, Vector3(tx, 0.74, tz), wood_l, 24)
	v.cylinder(0.05, 0.72, Vector3(tx, 0.37, tz), black, 10)
	v.cylinder(0.3, 0.03, Vector3(tx, 0.015, tz), black, 16)
	Geo.collider(b, Vector3(1.2, 0.75, 1.2), Vector3(tx, 0.375, tz))
	for ang in [PI * 0.5, PI * 1.5]:
		var cx := tx + cos(ang) * 0.95
		var cz := tz + sin(ang) * 0.95
		_box(Vector3(0.44, 0.05, 0.44), Vector3(cx, 0.46, cz), wood_d, false, ang)
		_box(Vector3(0.44, 0.45, 0.05), Vector3(cx + cos(ang) * 0.2, 0.7, cz + sin(ang) * 0.2), wood_d, false, ang + PI * 0.5)
		for lx in [-0.18, 0.18]:
			for lz in [-0.18, 0.18]:
				v.cylinder(0.02, 0.44, Vector3(cx + lx, 0.22, cz + lz), black, 6)
	# Lampu gantung
	v.cylinder(0.01, 2.0, Vector3(tx, 3.1, tz), black, 6)
	v.cone(0.12, 0.4, 0.3, Vector3(tx, 2.0, tz), lamp_warm, 18)
	v.sphere(0.07, Vector3(tx, 1.9, tz), lamp_warm, 8, 4)


func _entry() -> void:
	_box(Vector3(1.3, 0.8, 0.35), Vector3(-2.6, 0.4, 6.4), wood_d, true)
	_box(Vector3(0.7, 1.0, 0.03), Vector3(-2.6, 1.6, 6.58), metal)
	_box(Vector3(0.6, 0.12, 0.25), Vector3(-2.6, 0.86, 6.4), Mats.flat(Color(0.5, 0.2, 0.2), 0.8))
	_plant(Vector3(1.7, 0.0, 6.0), 1.0)
	_plant(Vector3(-7.0, 0.0, 5.9), 1.15)
	# Rak sepatu
	_box(Vector3(0.9, 0.4, 0.3), Vector3(2.6, 0.2, 6.4), wood_l, true)
	for k in 3:
		v.box_rot(Vector3(0.22, 0.09, 0.08), Vector3(2.35 + k * 0.28, 0.45, 6.4), Mats.flat(Color(0.2 + k * 0.2, 0.25, 0.3), 0.8), Vector3(0.0, 0.1 * k, 0.0))


func _decor() -> void:
	# Poster (quad tipis menghadap ke dalam ruangan)
	_poster(Vector3(2.4, 1.7, -6.54), 0.0, 0)
	_poster(Vector3(-7.54, 1.7, -5.6), PI * 0.5, 1)
	_poster(Vector3(-3.5, 1.7, 6.54), PI, 2)
	# Tirai di semua jendela (dua panel tiap jendela)
	var curtain := Mats.pbr("fabric", Color(1.4, 1.3, 1.15), 1.0, 0.95)
	var back_w := [[-0.5, 2.0], [5.4, 1.6]]
	for wnd in back_w:
		for sx in [-1.0, 1.0]:
			_box(Vector3(0.45, 2.2, 0.06), Vector3(wnd[0] + sx * (wnd[1] * 0.5 + 0.1), 1.9, -6.5), curtain)
	for wnd in [[-3.8, 1.6], [0.6, 1.4]]:
		for sz in [-1.0, 1.0]:
			_box(Vector3(0.06, 2.2, 0.45), Vector3(-7.5, 1.9, wnd[0] + sz * (wnd[1] * 0.5 + 0.1)), curtain)
	for wnd in [[-3.2, 1.8], [3.0, 1.8]]:
		for sz in [-1.0, 1.0]:
			_box(Vector3(0.06, 2.2, 0.45), Vector3(7.5, 1.9, wnd[0] + sz * (wnd[1] * 0.5 + 0.1)), curtain)


func _poster(pos: Vector3, yaw: float, index: int) -> void:
	var q := BoxMesh.new()
	q.size = Vector3(0.9, 1.25, 0.03)
	v.add_mesh(q, Transform3D(Basis(Vector3.UP, yaw), pos), Mats.poster(index))
