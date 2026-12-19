class_name Geo
extends RefCounted
## Pembuat geometri kotak + material bersama (cache) untuk dunia prosedural.

static var _cache := {}
static var _lamp: StandardMaterial3D
static var _window: StandardMaterial3D


static func mat(color: Color, roughness := 0.85, metallic := 0.0) -> StandardMaterial3D:
	var key := "%s|%s|%s" % [color.to_html(), roughness, metallic]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	_cache[key] = m
	return m


## Material lampu jalan (emisi diatur siklus siang-malam).
static func lamp_material() -> StandardMaterial3D:
	if _lamp == null:
		_lamp = StandardMaterial3D.new()
		_lamp.albedo_color = Color(0.9, 0.9, 0.85)
		_lamp.emission_enabled = true
		_lamp.emission = Color(1.0, 0.85, 0.55)
		_lamp.emission_energy_multiplier = 0.0
	return _lamp


## Material kaca jendela (menyala hangat saat malam).
static func window_material() -> StandardMaterial3D:
	if _window == null:
		_window = StandardMaterial3D.new()
		_window.albedo_color = Color(0.12, 0.2, 0.3)
		_window.metallic = 0.6
		_window.roughness = 0.15
		_window.emission_enabled = true
		_window.emission = Color(1.0, 0.9, 0.65)
		_window.emission_energy_multiplier = 0.0
	return _window


## Kotak dengan mesh; jika solid, dibungkus StaticBody3D (layer dunia).
static func box(parent: Node, size: Vector3, pos: Vector3, material: Material,
		solid := true, layer := 1) -> Node3D:
	if solid:
		var body := StaticBody3D.new()
		body.position = pos
		body.collision_layer = layer
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		body.add_child(cs)
		body.add_child(_mesh(size, material))
		parent.add_child(body)
		return body
	var mi := _mesh(size, material)
	mi.position = pos
	parent.add_child(mi)
	return mi


## Tabrakan kotak saja (tanpa visual); dipakai bersama MeshBatch.
static func collider(parent: Node, size: Vector3, pos: Vector3, layer := 1, yaw := 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation.y = yaw
	body.collision_layer = layer
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	parent.add_child(body)
	return body


## Kotak tak terlihat yang hanya punya tabrakan (pagar batas dunia).
static func invisible_wall(parent: Node, size: Vector3, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	parent.add_child(body)


static func _mesh(size: Vector3, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = material
	return mi
