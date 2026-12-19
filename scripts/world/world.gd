class_name CityWorld
extends Node3D
## Kota teknologi prosedural: medan berbukit, jalan lengkap, blok, gedung bergaya, taman,
## pepohonan, lampu jalan, lampu lalu lintas, mobil parkir, dan siluet gedung kejauhan.
## Visual digabung lewat MeshBatch agar draw call tetap rendah.

const BLOCK := 40.0
const ROAD := 12.0
const PITCH := BLOCK + ROAD
const COLS := 4
const ROWS := 3
const PAD_TOP := 0.02
const TERRAIN_EXTENT := 420.0
const TERRAIN_CELLS := 104

var spawn_position := Vector3.ZERO
var spawn_yaw := 0.0
## Nama lokasi -> Door
var doors: Dictionary = {}
var locations: Dictionary = {} # nama -> posisi dunia (tengah gedung)
var computer_station: ComputerStation

var _ground := MeshBatch.new()   # aspal, trotoar, marka (tanpa bayangan)
var _props := MeshBatch.new()    # pohon, lampu, mobil, bangku, dll
var _far := MeshBatch.new()      # siluet gedung jauh
var _prop_body: StaticBody3D
var _noise := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()
var _door_x_by_block: Dictionary = {}


func build() -> void:
	_rng.seed = 4242
	_noise.seed = 11
	_noise.frequency = 0.006
	_prop_body = StaticBody3D.new()
	_prop_body.collision_layer = 1
	_prop_body.collision_mask = 0
	add_child(_prop_body)
	_build_terrain()
	_build_roads()
	_build_blocks()
	_build_markings()
	_build_street_furniture()
	_build_parked_cars()
	_build_skyline()
	_ground.instance(self, false)
	_props.instance(self)
	_far.instance(self, false)
	_build_boundaries()


func _cell_center(i: int, j: int) -> Vector3:
	return Vector3((i - (COLS - 1) * 0.5) * PITCH, 0.0, (j - (ROWS - 1) * 0.5) * PITCH)


func terrain_height(x: float, z: float) -> float:
	var dx := maxf(absf(x) - 125.0, 0.0)
	var dz := maxf(absf(z) - 100.0, 0.0)
	var r := sqrt(dx * dx + dz * dz)
	var k := smoothstep(30.0, 260.0, r)
	var n := _noise.get_noise_2d(x, z) * 0.5 + 0.5
	return -0.03 + k * (6.0 + n * 34.0)


# --- Medan ---------------------------------------------------------------

func _build_terrain() -> void:
	var n := TERRAIN_CELLS
	var step := TERRAIN_EXTENT * 2.0 / n
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	for iz in n + 1:
		for ix in n + 1:
			var x := -TERRAIN_EXTENT + ix * step
			var z := -TERRAIN_EXTENT + iz * step
			verts.append(Vector3(x, terrain_height(x, z), z))
			var hx := terrain_height(x + step, z) - terrain_height(x - step, z)
			var hz := terrain_height(x, z + step) - terrain_height(x, z - step)
			norms.append(Vector3(-hx, 2.0 * step, -hz).normalized())
			uvs.append(Vector2(x, z) * 0.02)
	var idx := PackedInt32Array()
	for iz in n:
		for ix in n:
			var a := iz * (n + 1) + ix
			var b := a + 1
			var c := a + n + 1
			var d := c + 1
			idx.append_array([a, c, b, b, c, d])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, Mats.pbr("grass", Color(0.85, 1.0, 0.8), 6.0, 0.95))
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.shape = mesh.create_trimesh_shape()
	body.add_child(cs)
	add_child(body)


func _build_roads() -> void:
	var city_w := COLS * PITCH + ROAD
	var city_d := ROWS * PITCH + ROAD
	Geo.collider(self, Vector3(city_w, 0.5, city_d), Vector3(0.0, -0.25, 0.0))
	_ground.box(Vector3(city_w, 0.5, city_d), Vector3(0.0, -0.25, 0.0),
			Mats.pbr("asphalt", Color(1.4, 1.4, 1.45), 5.0, 0.8))


# --- Blok dan gedung -------------------------------------------------------

func _lot(p_name: String, w: float, h: float, d: float, wall: Color, accent: Color,
		enter: bool, style: String) -> Dictionary:
	return {"name": p_name, "size": Vector3(w, h, d), "wall": wall, "accent": accent,
			"enter": enter, "style": style}


func _build_blocks() -> void:
	var lots: Array = [
		_lot("Gudang Elektronik", 32.0, 9.0, 26.0, Color(0.55, 0.58, 0.62), Color(0.95, 0.65, 0.2), true, "warehouse"),
		_lot("Gedung Perkantoran", 26.0, 30.0, 22.0, Color(0.72, 0.76, 0.8), Color(0.2, 0.55, 0.9), true, "office"),
		_lot("Fasilitas ISP", 28.0, 11.0, 22.0, Color(0.6, 0.64, 0.7), Color(0.2, 0.8, 0.7), true, "isp"),
		_lot("Data Center", 34.0, 12.0, 28.0, Color(0.32, 0.35, 0.4), Color(0.1, 0.85, 0.5), true, "datacenter"),
		_lot("Distrik Industri", 34.0, 10.0, 26.0, Color(0.5, 0.45, 0.4), Color(0.9, 0.4, 0.15), true, "industrial"),
		{},
		_lot("Toko Hardware", 28.0, 8.0, 20.0, Color(0.8, 0.8, 0.82), Color(0.85, 0.15, 0.2), true, "store"),
		_lot("Ruang Server", 22.0, 8.0, 18.0, Color(0.38, 0.42, 0.48), Color(0.4, 0.5, 1.0), true, "server"),
		_lot("Apartemen", 16.0, 16.0, 14.0, Color(0.82, 0.74, 0.64), Color(0.35, 0.6, 0.85), true, "apartment"),
		_lot("Bengkel PC", 24.0, 7.0, 20.0, Color(0.25, 0.28, 0.32), Color(0.2, 0.7, 1.0), true, "workshop"),
		_lot("Rumah Susun", 28.0, 20.0, 20.0, Color(0.7, 0.6, 0.55), Color(0.5, 0.5, 0.5), false, "residential"),
		_lot("Gedung Niaga", 28.0, 16.0, 22.0, Color(0.62, 0.68, 0.66), Color(0.4, 0.4, 0.5), false, "commercial"),
	]
	var pad_mat := Mats.pbr("paving", Color(0.85, 0.85, 0.82), 4.0, 0.85)
	for idx in lots.size():
		var i := idx % COLS
		var j := idx / COLS
		var c := _cell_center(i, j)
		var lot: Dictionary = lots[idx]
		if lot.is_empty():
			_build_park(c)
			continue
		Geo.collider(self, Vector3(BLOCK, 0.04, BLOCK), Vector3(c.x, 0.0, c.z))
		_ground.box(Vector3(BLOCK, 0.04, BLOCK), Vector3(c.x, 0.0, c.z), pad_mat)
		_curbs(c)
		var sz: Vector3 = lot["size"]
		var b := Building.new()
		b.position = Vector3(c.x, PAD_TOP, c.z + BLOCK * 0.5 - 5.0 - sz.z * 0.5)
		add_child(b)
		b.build(lot)
		locations[lot["name"]] = b.global_position
		if b.door != null:
			doors[lot["name"]] = b.door
		if lot["name"] == "Apartemen":
			computer_station = ApartmentInterior.furnish(b)
			spawn_position = Vector3(b.position.x, PAD_TOP + 0.1, b.position.z + sz.z * 0.5 + 3.5)
			spawn_yaw = 0.0
		_door_x_by_block[Vector2i(i, j)] = c.x
		_block_edge_trees(c, b.position, sz)
		if sz.z <= 22.0:
			_back_lot(c, b.position, sz)


func _curbs(c: Vector3) -> void:
	var curb := Mats.pbr("concrete", Color(0.95, 0.95, 0.95), 2.0, 0.9)
	var e := BLOCK * 0.5 - 0.12
	_ground.box(Vector3(BLOCK, 0.12, 0.24), Vector3(c.x, 0.08, c.z + e), curb)
	_ground.box(Vector3(BLOCK, 0.12, 0.24), Vector3(c.x, 0.08, c.z - e), curb)
	_ground.box(Vector3(0.24, 0.12, BLOCK - 0.5), Vector3(c.x + e, 0.08, c.z), curb)
	_ground.box(Vector3(0.24, 0.12, BLOCK - 0.5), Vector3(c.x - e, 0.08, c.z), curb)


func _build_park(c: Vector3) -> void:
	Geo.collider(self, Vector3(BLOCK, 0.04, BLOCK), Vector3(c.x, 0.0, c.z))
	_ground.box(Vector3(BLOCK, 0.04, BLOCK), Vector3(c.x, 0.0, c.z), Mats.pbr("grass", Color(0.95, 1.1, 0.9), 4.0, 0.95))
	_curbs(c)
	# Jalan setapak bersilang + plaza tengah dengan air mancur
	var path := Mats.pbr("paving", Color(0.9, 0.9, 0.86), 3.0, 0.85)
	_ground.box(Vector3(2.6, 0.05, BLOCK - 2.0), Vector3(c.x, 0.03, c.z), path)
	_ground.box(Vector3(BLOCK - 2.0, 0.05, 2.6), Vector3(c.x, 0.031, c.z), path)
	_ground.cylinder(5.0, 0.06, Vector3(c.x, 0.04, c.z), path, 28)
	var stone := Mats.pbr("concrete", Color(1.2, 1.2, 1.2), 2.0, 0.8)
	_props.cylinder(2.3, 0.55, Vector3(c.x, 0.3, c.z), stone, 24)
	_props.cylinder(2.0, 0.1, Vector3(c.x, 0.58, c.z), Mats.emissive(Color(0.2, 0.5, 0.8), 0.6), 24)
	_props.cylinder(0.3, 1.4, Vector3(c.x, 1.0, c.z), stone, 10)
	_props.cylinder(0.9, 0.12, Vector3(c.x, 1.65, c.z), stone, 16)
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 2.3
	shape.height = 0.6
	cs.shape = shape
	cs.position = Vector3(c.x, 0.3, c.z)
	_prop_body.add_child(cs)
	# Pohon taman dan bangku
	for gx in 4:
		for gz in 4:
			if (gx == 1 or gx == 2) and (gz == 1 or gz == 2):
				continue
			var p := Vector3(c.x + (gx - 1.5) * 9.0 + _rng.randf_range(-2.0, 2.0), 0.0,
					c.z + (gz - 1.5) * 9.0 + _rng.randf_range(-2.0, 2.0))
			if absf(p.x - c.x) < 2.4 or absf(p.z - c.z) < 2.4:
				p.x += 3.4
			_tree(p, _rng.randf_range(0.9, 1.35))
	for k in 4:
		var a := k * PI * 0.5 + PI * 0.25
		_bench(Vector3(c.x + cos(a) * 7.5, 0.0, c.z + sin(a) * 7.5), a + PI * 0.5)


func _block_edge_trees(c: Vector3, bpos: Vector3, sz: Vector3) -> void:
	var e := BLOCK * 0.5 - 1.6
	var x := -BLOCK * 0.5 + 6.0
	while x <= BLOCK * 0.5 - 6.0:
		var tx := c.x + x
		var door_zone := absf(tx - bpos.x) < 4.0
		if not door_zone:
			_tree(Vector3(tx, 0.0, c.z + e), _rng.randf_range(0.85, 1.15))
		_tree(Vector3(tx, 0.0, c.z - e), _rng.randf_range(0.85, 1.15))
		x += 9.0
	var z := -BLOCK * 0.5 + 6.0
	while z <= BLOCK * 0.5 - 6.0:
		_tree(Vector3(c.x + e, 0.0, c.z + z), _rng.randf_range(0.85, 1.15))
		_tree(Vector3(c.x - e, 0.0, c.z + z), _rng.randf_range(0.85, 1.15))
		z += 9.0


func _back_lot(c: Vector3, bpos: Vector3, sz: Vector3) -> void:
	# Area parkir di belakang gedung kecil.
	var z0 := bpos.z - sz.z * 0.5 - 2.0
	var lot_depth := (z0 - (c.z - BLOCK * 0.5)) - 2.0
	if lot_depth < 6.0:
		return
	var cz := z0 - lot_depth * 0.5 - 0.5
	_ground.box(Vector3(BLOCK - 4.0, 0.03, lot_depth), Vector3(c.x, 0.045, cz), Mats.pbr("asphalt", Color(1.6, 1.6, 1.65), 4.0, 0.85))
	var line := Mats.flat(Color(0.9, 0.9, 0.9), 0.8)
	for k in 7:
		_ground.box(Vector3(0.12, 0.01, 4.6), Vector3(c.x - 14.0 + k * 4.7, 0.065, cz), line)
	for k in 6:
		if _rng.randf() < 0.65:
			CarBuilder.add(_props, Vector3(c.x - 11.65 + k * 4.7, 0.05, cz), PI * 0.5 * (1.0 if k % 2 == 0 else -1.0) + PI * 0.5, _rng.randi_range(0, 6))
			_prop_body_box(Vector3(4.5, 1.4, 2.0), Vector3(c.x - 11.65 + k * 4.7, 0.75, cz))


# --- Prop ---------------------------------------------------------------

func _prop_body_box(size: Vector3, pos: Vector3, yaw := 0.0) -> void:
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	cs.position = pos
	cs.rotation.y = yaw
	_prop_body.add_child(cs)


func _tree(pos: Vector3, scale: float) -> void:
	var packed := AssetLib.scene("tree")
	if packed != null:
		var inst := packed.instantiate() as Node3D
		inst.position = pos
		inst.scale = Vector3.ONE * scale
		add_child(inst)
	else:
		var bark := Mats.pbr("bark", Color(1, 1, 1), 1.0, 0.9)
		var leaf := Mats.pbr("leaf", Color(0.85 + _rng.randf() * 0.2, 1.0, 0.85), 2.0, 0.9)
		var h := 3.4 * scale
		_props.cone(0.15 * scale, 0.24 * scale, h, pos + Vector3(0.0, h * 0.5, 0.0), bark, 8)
		for k in 4:
			var off := Vector3(_rng.randf_range(-0.9, 0.9), 0.0, _rng.randf_range(-0.9, 0.9)) * scale
			_props.sphere(_rng.randf_range(1.2, 1.7) * scale, pos + Vector3(0.0, h + 0.6 * scale + k * 0.35 * scale, 0.0) + off, leaf, 9, 5)
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.28 * scale
	shape.height = 3.0
	cs.shape = shape
	cs.position = pos + Vector3(0.0, 1.5, 0.0)
	_prop_body.add_child(cs)


func _bench(pos: Vector3, yaw: float) -> void:
	var bs := Basis(Vector3.UP, yaw)
	var wood := Mats.pbr("wood", Color(1.1, 1.0, 0.9), 1.0, 0.7)
	var metal := Mats.flat(Color(0.12, 0.13, 0.15), 0.4, 0.7)
	_props.box_b(Vector3(1.8, 0.06, 0.5), pos + bs * Vector3(0.0, 0.45, 0.0), wood, bs)
	_props.box_b(Vector3(1.8, 0.4, 0.05), pos + bs * Vector3(0.0, 0.75, 0.22), wood, bs * Basis.from_euler(Vector3(-0.15, 0.0, 0.0)))
	for sx in [-0.8, 0.8]:
		_props.box_b(Vector3(0.06, 0.45, 0.5), pos + bs * Vector3(sx, 0.22, 0.0), metal, bs)
	_prop_body_box(Vector3(1.8, 0.9, 0.55), pos + Vector3(0.0, 0.45, 0.0), yaw)


# --- Marka jalan ------------------------------------------------------------

func _near_road(v: float, count: int) -> bool:
	for k in count + 1:
		if absf(v - (k - count * 0.5) * PITCH) < ROAD * 0.5 + 3.6:
			return true
	return false


func _build_markings() -> void:
	var city_w := COLS * PITCH + ROAD
	var city_d := ROWS * PITCH + ROAD
	var yellow := Mats.flat(Color(0.92, 0.75, 0.15), 0.8)
	var white := Mats.flat(Color(0.92, 0.92, 0.9), 0.8)
	# Garis tengah ganda kuning dan garis tepi putih per ruas jalan.
	for k in COLS + 1:
		var x := (k - COLS * 0.5) * PITCH
		for s in ROWS + 1:
			var z0 := (s - 1 - ROWS * 0.5) * PITCH + ROAD * 0.5 + 3.6
			var z1 := (s - ROWS * 0.5) * PITCH - ROAD * 0.5 - 3.6
			if s == 0:
				z0 = -city_d * 0.5 + 1.0
			if s == ROWS + 1:
				continue
			if s == ROWS:
				z1 = city_d * 0.5 - 1.0
			if z1 - z0 < 2.0:
				continue
			var zc := (z0 + z1) * 0.5
			var ln := z1 - z0
			_ground.box(Vector3(0.12, 0.012, ln), Vector3(x - 0.15, 0.007, zc), yellow)
			_ground.box(Vector3(0.12, 0.012, ln), Vector3(x + 0.15, 0.007, zc), yellow)
			for sx in [-1.0, 1.0]:
				_ground.box(Vector3(0.15, 0.012, ln), Vector3(x + sx * (ROAD * 0.5 - 0.7), 0.007, zc), white)
	for k in ROWS + 1:
		var z := (k - ROWS * 0.5) * PITCH
		for s in COLS + 1:
			var x0 := (s - 1 - COLS * 0.5) * PITCH + ROAD * 0.5 + 3.6
			var x1 := (s - COLS * 0.5) * PITCH - ROAD * 0.5 - 3.6
			if s == 0:
				x0 = -city_w * 0.5 + 1.0
			if s == COLS:
				x1 = city_w * 0.5 - 1.0
			if x1 - x0 < 2.0:
				continue
			var xc := (x0 + x1) * 0.5
			var ln := x1 - x0
			_ground.box(Vector3(ln, 0.012, 0.12), Vector3(xc, 0.007, z - 0.15), yellow)
			_ground.box(Vector3(ln, 0.012, 0.12), Vector3(xc, 0.007, z + 0.15), yellow)
			for sz in [-1.0, 1.0]:
				_ground.box(Vector3(ln, 0.012, 0.15), Vector3(xc, 0.007, z + sz * (ROAD * 0.5 - 0.7)), white)
	# Zebra cross di setiap lengan persimpangan.
	for ix in COLS + 1:
		for iz in ROWS + 1:
			var cx := (ix - COLS * 0.5) * PITCH
			var cz := (iz - ROWS * 0.5) * PITCH
			var arms := []
			if ix < COLS:
				arms.append(Vector2(1, 0))
			if ix > 0:
				arms.append(Vector2(-1, 0))
			if iz < ROWS:
				arms.append(Vector2(0, 1))
			if iz > 0:
				arms.append(Vector2(0, -1))
			for arm in arms:
				var a: Vector2 = arm
				var dist := ROAD * 0.5 + 2.0
				for s in 8:
					var across := (s - 3.5) * 1.4
					var pos := Vector3(cx + a.x * dist - a.y * across, 0.007, cz + a.y * dist + a.x * across)
					var sz := Vector3(2.6, 0.012, 0.65) if a.x != 0.0 else Vector3(0.65, 0.012, 2.6)
					_ground.box(sz, pos, white)


# --- Perabot jalan ---------------------------------------------------------

func _build_street_furniture() -> void:
	var pole_mat := Mats.flat(Color(0.14, 0.15, 0.17), 0.45, 0.75)
	var lamp := Geo.lamp_material()
	var red := Mats.emissive(Color(1.0, 0.1, 0.05), 2.5)
	var green := Mats.emissive(Color(0.1, 1.0, 0.3), 2.5)
	var hydrant := Mats.flat(Color(0.8, 0.12, 0.1), 0.5, 0.3)
	var bin := Mats.flat(Color(0.18, 0.3, 0.22), 0.7, 0.2)
	for ix in COLS + 1:
		for iz in ROWS + 1:
			var x := (ix - COLS * 0.5) * PITCH
			var z := (iz - ROWS * 0.5) * PITCH
			var sx := 1.0 if ix < COLS else -1.0
			var sz := 1.0 if iz < ROWS else -1.0
			var px := x + sx * 6.8
			var pz := z + sz * 6.8
			# Lampu jalan: tiang, lengan melengkung, kepala lampu
			_props.cylinder(0.11, 7.0, Vector3(px, 3.52, pz), pole_mat, 10)
			_props.cylinder(0.2, 0.3, Vector3(px, 0.17, pz), pole_mat, 10)
			var toward := Vector3(-sx, 0.0, -sz).normalized()
			_props.box_rot(Vector3(0.09, 0.09, 1.6), Vector3(px + toward.x * 0.7, 7.1, pz + toward.z * 0.7), pole_mat,
					Vector3(0.0, atan2(toward.x, toward.z), 0.0))
			_props.box(Vector3(0.45, 0.1, 0.9), Vector3(px + toward.x * 1.5, 7.0, pz + toward.z * 1.5), pole_mat, atan2(toward.x, toward.z))
			_props.box(Vector3(0.35, 0.05, 0.7), Vector3(px + toward.x * 1.5, 6.94, pz + toward.z * 1.5), lamp, atan2(toward.x, toward.z))
			var pool := Decal.new()
			pool.size = Vector3(13.0, 8.0, 13.0)
			pool.position = Vector3(px + toward.x * 1.5, 3.4, pz + toward.z * 1.5)
			pool.texture_emission = _light_pool_texture()
			pool.emission_energy = 0.0
			pool.modulate = Color(1.0, 0.82, 0.55)
			pool.add_to_group("lamp_decals")
			add_child(pool)
			var cs := CollisionShape3D.new()
			var shape := CylinderShape3D.new()
			shape.radius = 0.16
			shape.height = 7.0
			cs.shape = shape
			cs.position = Vector3(px, 3.5, pz)
			_prop_body.add_child(cs)
			# Hidran dan tempat sampah di sudut
			_props.cylinder(0.14, 0.7, Vector3(px + sx * 1.3, 0.37, pz), hydrant, 10)
			_props.sphere(0.15, Vector3(px + sx * 1.3, 0.75, pz), hydrant, 8, 4)
			_props.cylinder(0.3, 0.85, Vector3(px, 0.45, pz + sz * 1.4), bin, 12)
			_props.cylinder(0.32, 0.06, Vector3(px, 0.9, pz + sz * 1.4), pole_mat, 12)
			# Lampu lalu lintas di sudut seberang (hanya persimpangan dalam kota)
			if ix > 0 and ix < COLS and iz > 0 and iz < ROWS:
				var tx := x - sx * 6.8
				var tz := z - sz * 6.8
				_props.cylinder(0.07, 5.0, Vector3(tx, 2.52, tz), pole_mat, 8)
				for k in 2:
					var face_dir := Vector3(sx if k == 0 else 0.0, 0.0, sz if k == 1 else 0.0)
					var head_pos := Vector3(tx, 4.6, tz) + face_dir * 0.2
					var yaw := atan2(face_dir.x, face_dir.z)
					_props.box(Vector3(0.34, 1.0, 0.3), head_pos, pole_mat, yaw)
					var green_on := (ix + iz + k) % 2 == 0
					_props.box(Vector3(0.2, 0.2, 0.05), head_pos + Vector3(0.0, 0.3, 0.0) + face_dir * 0.16, red if not green_on else pole_mat, yaw)
					_props.box(Vector3(0.2, 0.2, 0.05), head_pos + Vector3(0.0, -0.3, 0.0) + face_dir * 0.16, green if green_on else pole_mat, yaw)
				var tcs := CollisionShape3D.new()
				var tshape := CylinderShape3D.new()
				tshape.radius = 0.1
				tshape.height = 5.0
				tcs.shape = tshape
				tcs.position = Vector3(tx, 2.5, tz)
				_prop_body.add_child(tcs)


func _build_parked_cars() -> void:
	# Mobil parkir sejajar di tepi jalan.
	for k in COLS + 1:
		var x := (k - COLS * 0.5) * PITCH
		for s in ROWS:
			var z0 := (s - ROWS * 0.5) * PITCH + ROAD * 0.5 + 6.0
			var z1 := (s + 1 - ROWS * 0.5) * PITCH - ROAD * 0.5 - 6.0
			var z := z0
			while z < z1:
				if _rng.randf() < 0.28:
					var side := 1.0 if _rng.randf() < 0.5 else -1.0
					var cx := x + side * (ROAD * 0.5 - 2.2)
					CarBuilder.add(_props, Vector3(cx, 0.0, z), 0.0 if side < 0.0 else PI, _rng.randi_range(0, 6))
					_prop_body_box(Vector3(2.0, 1.4, 4.5), Vector3(cx, 0.7, z))
				z += 6.2
	for k in ROWS + 1:
		var z := (k - ROWS * 0.5) * PITCH
		for s in COLS:
			var x0 := (s - COLS * 0.5) * PITCH + ROAD * 0.5 + 6.0
			var x1 := (s + 1 - COLS * 0.5) * PITCH - ROAD * 0.5 - 6.0
			var x := x0
			while x < x1:
				if _rng.randf() < 0.22:
					var side := 1.0 if _rng.randf() < 0.5 else -1.0
					var cz := z + side * (ROAD * 0.5 - 2.2)
					CarBuilder.add(_props, Vector3(x, 0.0, cz), PI * 0.5 if side < 0.0 else -PI * 0.5, _rng.randi_range(0, 6))
					_prop_body_box(Vector3(4.5, 1.4, 2.0), Vector3(x, 0.7, cz))
				x += 6.2


# --- Siluet kota di kejauhan ------------------------------------------------

func _build_skyline() -> void:
	var body := Mats.pbr("concrete", Color(0.55, 0.62, 0.75), 6.0, 0.6)
	var bands := Geo.window_material()
	var count := 34
	for i in count:
		var ang := TAU * i / count + _rng.randf_range(-0.05, 0.05)
		var r := _rng.randf_range(330.0, 400.0)
		var x := cos(ang) * r * 1.25
		var z := sin(ang) * r * 0.95
		var base := terrain_height(x, z)
		if base > 34.0:
			continue
		var w := _rng.randf_range(20.0, 38.0)
		var d := _rng.randf_range(20.0, 38.0)
		var h := _rng.randf_range(60.0, 170.0)
		_far.box(Vector3(w, h, d), Vector3(x, base + h * 0.5 - 2.0, z), body, ang)
		var y := base + 4.0
		while y < base + h - 4.0:
			_far.box(Vector3(w + 0.4, 1.4, d + 0.4), Vector3(x, y, z), bands, ang)
			y += 5.5
		if _rng.randf() < 0.4:
			_far.cylinder(0.4, 18.0, Vector3(x, base + h + 8.0, z), Mats.flat(Color(0.7, 0.7, 0.72), 0.5, 0.6), 6)


func _build_boundaries() -> void:
	var e := 200.0
	Geo.invisible_wall(self, Vector3(2.0 * e, 60.0, 2.0), Vector3(0.0, 29.0, -e))
	Geo.invisible_wall(self, Vector3(2.0 * e, 60.0, 2.0), Vector3(0.0, 29.0, e))
	Geo.invisible_wall(self, Vector3(2.0, 60.0, 2.0 * e), Vector3(-e, 29.0, 0.0))
	Geo.invisible_wall(self, Vector3(2.0, 60.0, 2.0 * e), Vector3(e, 29.0, 0.0))


var _pool_tex: GradientTexture2D


func _light_pool_texture() -> GradientTexture2D:
	if _pool_tex == null:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(0, 0, 0, 1)])
		g.offsets = PackedFloat32Array([0.0, 1.0])
		_pool_tex = GradientTexture2D.new()
		_pool_tex.gradient = g
		_pool_tex.fill = GradientTexture2D.FILL_RADIAL
		_pool_tex.fill_from = Vector2(0.5, 0.5)
		_pool_tex.fill_to = Vector2(1.0, 0.5)
		_pool_tex.width = 128
		_pool_tex.height = 128
	return _pool_tex
