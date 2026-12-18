class_name CityWorld
extends Node3D
## Kota teknologi prosedural: jalan, blok, gedung, taman, lampu jalan.
## Grid 4x3 blok. Setiap lokasi utama adalah gedung yang bisa dimasuki.

const BLOCK := 40.0
const ROAD := 12.0
const PITCH := BLOCK + ROAD
const COLS := 4
const ROWS := 3
const PAD_TOP := 0.02

var spawn_position := Vector3.ZERO
var spawn_yaw := 0.0
## Nama lokasi -> Door
var doors: Dictionary = {}
var locations: Dictionary = {} # nama -> posisi dunia (tengah gedung)
var computer_station: ComputerStation


func build() -> void:
	_build_ground()
	_build_blocks()
	_build_markings()
	_build_lamps()
	_build_boundaries()


func _cell_center(i: int, j: int) -> Vector3:
	return Vector3((i - (COLS - 1) * 0.5) * PITCH, 0.0, (j - (ROWS - 1) * 0.5) * PITCH)


func _build_ground() -> void:
	Geo.box(self, Vector3(500.0, 1.0, 500.0), Vector3(0.0, -0.52, 0.0),
			Geo.mat(Color(0.30, 0.42, 0.25), 1.0))
	var city_w := COLS * PITCH + ROAD
	var city_d := ROWS * PITCH + ROAD
	Geo.box(self, Vector3(city_w, 0.5, city_d), Vector3(0.0, -0.25, 0.0),
			Geo.mat(Color(0.13, 0.13, 0.15), 0.95))


func _build_blocks() -> void:
	# [nama, lebar, tinggi, dalam, warna dinding, warna aksen, bisa dimasuki]
	var lots: Array = [
		["Gudang Elektronik", 32.0, 9.0, 26.0, Color(0.55, 0.58, 0.62), Color(0.95, 0.65, 0.2), true],
		["Gedung Perkantoran", 26.0, 30.0, 22.0, Color(0.72, 0.76, 0.8), Color(0.2, 0.55, 0.9), true],
		["Fasilitas ISP", 28.0, 11.0, 22.0, Color(0.6, 0.64, 0.7), Color(0.2, 0.8, 0.7), true],
		["Data Center", 34.0, 12.0, 28.0, Color(0.32, 0.35, 0.4), Color(0.1, 0.85, 0.5), true],
		["Distrik Industri", 34.0, 10.0, 26.0, Color(0.5, 0.45, 0.4), Color(0.9, 0.4, 0.15), true],
		null, # taman
		["Toko Hardware", 28.0, 8.0, 20.0, Color(0.8, 0.8, 0.82), Color(0.85, 0.15, 0.2), true],
		["Ruang Server", 22.0, 8.0, 18.0, Color(0.38, 0.42, 0.48), Color(0.4, 0.5, 1.0), true],
		["Apartemen", 24.0, 18.0, 20.0, Color(0.82, 0.74, 0.64), Color(0.35, 0.6, 0.85), true],
		["Bengkel PC", 24.0, 7.0, 20.0, Color(0.25, 0.28, 0.32), Color(0.2, 0.7, 1.0), true],
		["Rumah Susun", 28.0, 20.0, 20.0, Color(0.7, 0.6, 0.55), Color(0.5, 0.5, 0.5), false],
		["Gedung Niaga", 28.0, 16.0, 22.0, Color(0.62, 0.68, 0.66), Color(0.4, 0.4, 0.5), false],
	]
	var pad_mat := Geo.mat(Color(0.46, 0.46, 0.45), 0.95)
	for idx in lots.size():
		var i := idx % COLS
		var j := idx / COLS
		var c := _cell_center(i, j)
		var lot: Variant = lots[idx]
		if lot == null:
			_build_park(c)
			continue
		Geo.box(self, Vector3(BLOCK, 0.04, BLOCK), Vector3(c.x, 0.0, c.z), pad_mat)
		var size := Vector3(lot[1], lot[2], lot[3])
		var b := Building.new()
		b.position = Vector3(c.x, PAD_TOP, c.z + BLOCK * 0.5 - 5.0 - size.z * 0.5)
		add_child(b)
		b.build(lot[0], size, lot[4], lot[5], lot[6])
		locations[lot[0]] = b.global_position
		if b.door != null:
			doors[lot[0]] = b.door
		if lot[0] == "Apartemen":
			computer_station = ApartmentInterior.furnish(b)
			spawn_position = Vector3(b.position.x, PAD_TOP + 0.1, b.position.z + size.z * 0.5 + 3.5)
			spawn_yaw = 0.0


func _build_park(c: Vector3) -> void:
	Geo.box(self, Vector3(BLOCK, 0.04, BLOCK), Vector3(c.x, 0.0, c.z),
			Geo.mat(Color(0.26, 0.5, 0.24), 1.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1337
	var trunk := Geo.mat(Color(0.35, 0.24, 0.15), 1.0)
	var leaf := Geo.mat(Color(0.18, 0.42, 0.2), 1.0)
	for gx in 4:
		for gz in 4:
			var p := Vector3(c.x + (gx - 1.5) * 9.0 + rng.randf_range(-2.0, 2.0), 0.0,
					c.z + (gz - 1.5) * 9.0 + rng.randf_range(-2.0, 2.0))
			Geo.box(self, Vector3(0.5, 3.2, 0.5), Vector3(p.x, 1.62, p.z), trunk)
			var crown := MeshInstance3D.new()
			var sphere := SphereMesh.new()
			var r := rng.randf_range(1.8, 2.6)
			sphere.radius = r
			sphere.height = r * 2.0
			sphere.radial_segments = 12
			sphere.rings = 6
			crown.mesh = sphere
			crown.material_override = leaf
			crown.position = Vector3(p.x, 4.4, p.z)
			add_child(crown)


func _near_road(v: float, count: int) -> bool:
	for k in count + 1:
		if absf(v - (k - count * 0.5) * PITCH) < ROAD * 0.5 + 2.0:
			return true
	return false


func _build_markings() -> void:
	var city_w := COLS * PITCH + ROAD
	var city_d := ROWS * PITCH + ROAD
	var transforms: Array[Transform3D] = []
	for k in COLS + 1:
		var x := (k - COLS * 0.5) * PITCH
		var z := -city_d * 0.5 + 4.0
		while z < city_d * 0.5 - 2.0:
			if not _near_road(z, ROWS):
				transforms.append(Transform3D(Basis.IDENTITY, Vector3(x, 0.007, z)))
			z += 8.0
	for k in ROWS + 1:
		var z := (k - ROWS * 0.5) * PITCH
		var x := -city_w * 0.5 + 4.0
		while x < city_w * 0.5 - 2.0:
			if not _near_road(x, COLS):
				transforms.append(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, 0.007, z)))
			x += 8.0
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.35, 0.012, 3.0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for n in transforms.size():
		mm.set_instance_transform(n, transforms[n])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = Geo.mat(Color(0.9, 0.85, 0.4), 0.8)
	add_child(mmi)


func _build_lamps() -> void:
	var pole_mat := Geo.mat(Color(0.2, 0.2, 0.22), 0.5, 0.6)
	var lamp := Geo.lamp_material()
	for ix in COLS + 1:
		for iz in ROWS + 1:
			var x := (ix - COLS * 0.5) * PITCH
			var z := (iz - ROWS * 0.5) * PITCH
			var sx := 1.0 if ix < COLS else -1.0
			var sz := 1.0 if iz < ROWS else -1.0
			var px := x + sx * 6.8
			var pz := z + sz * 6.8
			Geo.box(self, Vector3(0.2, 6.5, 0.2), Vector3(px, 3.27, pz), pole_mat)
			Geo.box(self, Vector3(0.8, 0.12, 0.8), Vector3(px - sx * 0.4, 6.55, pz - sz * 0.4),
					lamp, false)


func _build_boundaries() -> void:
	var e := 200.0
	Geo.invisible_wall(self, Vector3(2.0 * e, 40.0, 2.0), Vector3(0.0, 19.0, -e))
	Geo.invisible_wall(self, Vector3(2.0 * e, 40.0, 2.0), Vector3(0.0, 19.0, e))
	Geo.invisible_wall(self, Vector3(2.0, 40.0, 2.0 * e), Vector3(-e, 19.0, 0.0))
	Geo.invisible_wall(self, Vector3(2.0, 40.0, 2.0 * e), Vector3(e, 19.0, 0.0))
