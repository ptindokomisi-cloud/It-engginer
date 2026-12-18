class_name InteractProxy
extends StaticBody3D
## Pemicu interaksi tetap (tidak menghalangi gerak) yang meneruskan interaksi
## ke node lain. Dipakai agar pintu terbuka tetap bisa ditutup dari ambang pintu.

var target: Node


func get_prompt() -> String:
	return str(target.call("get_prompt")) if target != null else ""


func interact(player: Node) -> void:
	if target != null:
		target.call("interact", player)


## Buat pemicu berukuran `size` di `pos` (lokal terhadap `parent`).
static func create(parent: Node3D, p_target: Node, size: Vector3, pos: Vector3) -> InteractProxy:
	var proxy := InteractProxy.new()
	proxy.target = p_target
	proxy.collision_layer = 2 # hanya interaksi, tidak menghalangi pemain
	proxy.collision_mask = 0
	proxy.position = pos
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	proxy.add_child(cs)
	parent.add_child(proxy)
	return proxy
