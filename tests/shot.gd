extends Node
## Alat dev: ambil tangkapan layar dari beberapa sudut (butuh tampilan; pakai xvfb-run).
## xvfb-run -a godot --path . --rendering-method gl_compatibility --resolution 1280x720 res://tests/shot.tscn

func _ready() -> void:
	_run.call_deferred()

func _shot(shot_name: String) -> void:
	for i in 3:
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png("/tmp/%s.png" % shot_name)
	print("saved ", shot_name)

func _at(player: Player, pos: Vector3, yaw: float, pitch: float) -> void:
	player.teleport(pos, yaw)
	player._pitch = pitch
	player._head.rotation.x = pitch
	await get_tree().create_timer(0.5).timeout

func _run() -> void:
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(main)
	await get_tree().create_timer(0.5).timeout
	var world: CityWorld = main.world
	var player: Player = main.player
	main.hud.root.visible = false
	main.day_night.hour = 11.0
	main.day_night.skip_hours(0.0)
	var o: Vector3 = world.locations["Gedung Perkantoran"]
	var dc: Vector3 = world.locations["Data Center"]
	var ap: Vector3 = world.locations["Apartemen"]
	await _at(player, Vector3(-52.0, 0.1, 40.0), 0.0, 0.05)
	await _shot("kota1")
	await _at(player, Vector3(o.x, 0.1, o.z + 20.0), 0.0, 0.3)
	await _shot("kantor")
	await _at(player, Vector3(dc.x + 6.0, 0.1, dc.z + 22.0), 0.2, 0.12)
	await _shot("datacenter")
	await _at(player, Vector3(ap.x, 0.1, ap.z + 5.0), 0.0, -0.05)
	await _shot("interior1")
	await _at(player, Vector3(ap.x + 2.0, 0.1, ap.z), PI * 0.5, -0.05)
	await _shot("interior2")
	await _at(player, Vector3(ap.x - 1.0, 0.1, ap.z), -PI * 0.5, -0.05)
	await _shot("interior3")
	main.day_night.hour = 21.0
	main.day_night.skip_hours(0.0)
	await _at(player, Vector3(-52.0, 0.1, 40.0), 0.0, 0.05)
	await _shot("malam")
	get_tree().quit()
