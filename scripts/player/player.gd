class_name Player
extends CharacterBody3D
## Pemain: gerak, kamera orang pertama/ketiga, dan interaksi lewat raycast.
## Antarmuka interaksi: node dengan get_prompt() dan interact(player).

signal prompt_changed(text: String)
signal view_changed(first_person: bool)

const WALK_SPEED := 3.6
const RUN_SPEED := 6.2
const ACCEL := 20.0
const GRAVITY := 22.0
const EYE_HEIGHT := 1.62
const SEATED_EYE_HEIGHT := 1.2
const THIRD_PERSON_DISTANCE := 3.4
const INTERACT_RANGE := 2.8
const PITCH_LIMIT := 1.4
const MOUSE_SENSITIVITY := 0.0025

var touch_controls: TouchControls
var first_person := true
var input_enabled := true
var respawn_position := Vector3.ZERO

var _yaw := 0.0
var _pitch := 0.0
var _prompt := ""
var _target: Node = null
var _head: Node3D
var _arm: SpringArm3D
var _camera: Camera3D
var _ray: RayCast3D
var _visual: Node3D
var _view_tween: Tween
var _seated := false


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	floor_snap_length = 0.3
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.75
	cs.shape = cap
	cs.position = Vector3(0.0, 0.875, 0.0)
	add_child(cs)
	_build_visual()

	_head = Node3D.new()
	_head.position = Vector3(0.0, EYE_HEIGHT, 0.0)
	add_child(_head)

	_arm = SpringArm3D.new()
	var probe := SphereShape3D.new()
	probe.radius = 0.2
	_arm.shape = probe
	_arm.collision_mask = 1
	_arm.margin = 0.15
	_arm.spring_length = 0.0
	_head.add_child(_arm)

	_camera = Camera3D.new()
	_camera.fov = 75.0
	_camera.near = 0.05
	_camera.far = 1200.0
	_arm.add_child(_camera)
	_camera.make_current()

	_ray = RayCast3D.new()
	_ray.target_position = Vector3(0.0, 0.0, -INTERACT_RANGE)
	_ray.collision_mask = 2
	_ray.collide_with_areas = false
	_ray.collide_with_bodies = true
	_head.add_child(_ray)

	set_view(first_person, false)


func _build_visual() -> void:
	_visual = Node3D.new()
	add_child(_visual)
	Geo.box(_visual, Vector3(0.36, 0.75, 0.24), Vector3(0.0, 0.375, 0.0),
			Geo.mat(Color(0.16, 0.17, 0.2), 0.8), false)
	Geo.box(_visual, Vector3(0.5, 0.62, 0.28), Vector3(0.0, 1.06, 0.0),
			Geo.mat(Color(0.1, 0.55, 0.55), 0.7), false)
	var head := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.17
	sphere.height = 0.34
	head.mesh = sphere
	head.material_override = Geo.mat(Color(0.86, 0.7, 0.58), 0.8)
	head.position = Vector3(0.0, 1.5, 0.0)
	_visual.add_child(head)
	# Visor kecil di depan agar arah hadap terlihat.
	Geo.box(_visual, Vector3(0.22, 0.07, 0.06), Vector3(0.0, 1.53, -0.15),
			Geo.mat(Color(0.05, 0.06, 0.09), 0.3, 0.5), false)


func _physics_process(delta: float) -> void:
	var move := Vector2.ZERO
	var run := false
	if input_enabled:
		move = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		run = Input.is_action_pressed("run")
		if touch_controls != null and touch_controls.move_vector.length() > 0.01:
			move = touch_controls.move_vector
			run = move.length() > 0.9
	var speed := RUN_SPEED if run else WALK_SPEED * clampf(move.length() / 0.9, 0.0, 1.0)
	if move.length() < 0.01:
		speed = 0.0
	var dir := (transform.basis * Vector3(move.x, 0.0, move.y)).normalized() if speed > 0.0 else Vector3.ZERO
	var target := dir * speed
	var horiz := Vector2(velocity.x, velocity.z).move_toward(Vector2(target.x, target.z), ACCEL * delta)
	velocity.x = horiz.x
	velocity.z = horiz.y
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()
	if global_position.y < -10.0:
		teleport(respawn_position, _yaw)
	_update_interaction()


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		apply_look((event as InputEventMouseMotion).relative * MOUSE_SENSITIVITY)
	elif event.is_action_pressed("interact"):
		try_interact()
	elif event.is_action_pressed("toggle_view"):
		toggle_view()


## Putar kamera; delta dalam radian (x = yaw, y = pitch).
func apply_look(delta: Vector2) -> void:
	_yaw -= delta.x
	_pitch = clampf(_pitch - delta.y, -PITCH_LIMIT, PITCH_LIMIT)
	rotation.y = _yaw
	_head.rotation.x = _pitch


func try_interact() -> void:
	if not input_enabled or _target == null:
		return
	_target.interact(self)
	_update_interaction()


func toggle_view() -> void:
	if input_enabled:
		set_view(not first_person)


func set_view(fp: bool, animate := true) -> void:
	first_person = fp
	var target := 0.0 if fp else THIRD_PERSON_DISTANCE
	if _view_tween != null:
		_view_tween.kill()
	if animate and is_inside_tree():
		if not fp:
			_visual.visible = true
		_view_tween = create_tween()
		_view_tween.tween_property(_arm, "spring_length", target, 0.25)
		if fp:
			_view_tween.tween_callback(func() -> void: _visual.visible = false)
	else:
		_arm.spring_length = target
		_visual.visible = not fp
	view_changed.emit(fp)


## Duduk di kursi: kamera diturunkan, badan disembunyikan, pandangan ke monitor.
func sit_at(pos: Vector3, yaw := 0.0) -> void:
	teleport(pos, yaw)
	_seated = true
	_head.position.y = SEATED_EYE_HEIGHT
	_pitch = -0.04
	_head.rotation.x = _pitch
	set_view(true, false)


func stand_up() -> void:
	_seated = false
	_head.position.y = EYE_HEIGHT


func is_seated() -> bool:
	return _seated


func teleport(pos: Vector3, yaw := 0.0) -> void:
	global_position = pos
	velocity = Vector3.ZERO
	_yaw = yaw
	rotation.y = yaw
	reset_physics_interpolation()


func get_state() -> Dictionary:
	return {
		"position": [global_position.x, global_position.y, global_position.z],
		"yaw": _yaw,
		"pitch": _pitch,
		"first_person": first_person,
	}


func apply_state(state: Dictionary) -> void:
	var p: Variant = state.get("position")
	if p is Array and (p as Array).size() == 3:
		var arr: Array = p
		teleport(Vector3(float(arr[0]), clampf(float(arr[1]), 0.0, 100.0), float(arr[2])),
				float(state.get("yaw", 0.0)))
	_pitch = clampf(float(state.get("pitch", 0.0)), -PITCH_LIMIT, PITCH_LIMIT)
	_head.rotation.x = _pitch
	set_view(bool(state.get("first_person", true)), false)


func _update_interaction() -> void:
	var found: Node = null
	if _ray.is_colliding():
		found = _find_interactable(_ray.get_collider() as Node)
	_target = found
	var text := ""
	if found != null:
		text = str(found.call("get_prompt"))
	if text != _prompt:
		_prompt = text
		prompt_changed.emit(text)


func _find_interactable(node: Node) -> Node:
	while node != null:
		if node.has_method("interact") and node.has_method("get_prompt"):
			return node
		node = node.get_parent()
	return null
