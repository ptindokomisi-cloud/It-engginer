class_name Door
extends Node3D
## Pintu berengsel. Node ini adalah engsel; panel (StaticBody3D) menjadi anaknya.
## Mengimplementasikan antarmuka interaksi: get_prompt() dan interact(player).

const OPEN_ANGLE := 100.0
const ANIM_TIME := 0.45

var is_open := false
var _tween: Tween


func build(width: float, height: float, thickness := 0.12) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1 | 2 # dunia + interaksi
	body.collision_mask = 0
	body.position = Vector3(width * 0.5, height * 0.5, 0.0)
	var size := Vector3(width, height, thickness)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = Geo.mat(Color(0.22, 0.25, 0.3), 0.4, 0.3)
	body.add_child(mi)
	add_child(body)
	# Jendela kaca kecil, pelat bawah, dan gagang.
	Geo.box(body, Vector3(width * 0.5, height * 0.34, thickness + 0.02), Vector3(0.0, height * 0.18, 0.0),
			Mats.glass(Color(0.12, 0.2, 0.28)), false)
	Geo.box(body, Vector3(width * 0.9, 0.3, thickness + 0.02), Vector3(0.0, -height * 0.5 + 0.2, 0.0),
			Geo.mat(Color(0.5, 0.52, 0.56), 0.35, 0.8), false)
	# Gagang pintu menembus kedua sisi.
	Geo.box(body, Vector3(0.05, 0.05, thickness + 0.22),
			Vector3(width * 0.5 - 0.18, 0.0, 0.0),
			Geo.mat(Color(0.85, 0.85, 0.88), 0.3, 0.9), false)


func get_prompt() -> String:
	return "Tutup pintu" if is_open else "Buka pintu"


func interact(_player: Node) -> void:
	set_open(not is_open)


func set_open(value: bool, animate := true) -> void:
	is_open = value
	var target := OPEN_ANGLE if is_open else 0.0
	if _tween != null:
		_tween.kill()
	if not animate or not is_inside_tree():
		rotation_degrees.y = target
		return
	_tween = create_tween()
	_tween.tween_property(self, "rotation_degrees:y", target, ANIM_TIME) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
