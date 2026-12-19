class_name MeshBatch
extends RefCounted
## Menggabungkan banyak primitif menjadi satu ArrayMesh (satu surface per material).
## Mengurangi draw call secara drastis untuk detail fasad, prop jalan, dsb.
## Hanya rotasi + translasi (tanpa skala tak-seragam) agar normal tetap benar.

var _st: Dictionary = {}


func _surface(mat: Material) -> SurfaceTool:
	var st: SurfaceTool = _st.get(mat)
	if st == null:
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_st[mat] = st
	return st


func add_mesh(mesh: Mesh, xf: Transform3D, mat: Material) -> void:
	_surface(mat).append_from(mesh, 0, xf)


func box(size: Vector3, pos: Vector3, mat: Material, yaw := 0.0) -> void:
	var m := BoxMesh.new()
	m.size = size
	add_mesh(m, Transform3D(Basis(Vector3.UP, yaw), pos), mat)


func box_b(size: Vector3, pos: Vector3, mat: Material, basis: Basis) -> void:
	var m := BoxMesh.new()
	m.size = size
	add_mesh(m, Transform3D(basis, pos), mat)


func cyl_b(radius: float, height: float, pos: Vector3, mat: Material, basis: Basis, segments := 12) -> void:
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = height
	m.radial_segments = segments
	m.rings = 1
	add_mesh(m, Transform3D(basis, pos), mat)


func box_rot(size: Vector3, pos: Vector3, mat: Material, rot: Vector3) -> void:
	var m := BoxMesh.new()
	m.size = size
	add_mesh(m, Transform3D(Basis.from_euler(rot), pos), mat)


func cylinder(radius: float, height: float, pos: Vector3, mat: Material,
		segments := 12, rot := Vector3.ZERO) -> void:
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = height
	m.radial_segments = segments
	m.rings = 1
	add_mesh(m, Transform3D(Basis.from_euler(rot), pos), mat)


func cone(r_top: float, r_bottom: float, height: float, pos: Vector3, mat: Material, segments := 12) -> void:
	var m := CylinderMesh.new()
	m.top_radius = r_top
	m.bottom_radius = r_bottom
	m.height = height
	m.radial_segments = segments
	m.rings = 1
	add_mesh(m, Transform3D(Basis.IDENTITY, pos), mat)


func sphere(radius: float, pos: Vector3, mat: Material, segments := 10, rings := 6) -> void:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = segments
	m.rings = rings
	add_mesh(m, Transform3D(Basis.IDENTITY, pos), mat)


func build() -> ArrayMesh:
	var am := ArrayMesh.new()
	for mat in _st:
		var st: SurfaceTool = _st[mat]
		st.commit(am)
		am.surface_set_material(am.get_surface_count() - 1, mat)
	return am


## Bangun sebagai MeshInstance3D siap pakai.
func instance(parent: Node, cast_shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = build()
	if not cast_shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi
