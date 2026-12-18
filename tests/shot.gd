extends Node

func _ready() -> void:
	_run.call_deferred()

func _shot(name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png("/tmp/%s.png" % name)
	print("saved ", name, " ", img.get_size())

func _run() -> void:
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(main)
	await get_tree().create_timer(0.5).timeout
	var world: CityWorld = main.world
	var player: Player = main.player
	var st := world.computer_station
	var base := st.global_position
	# Pandangan interior apartemen dari dekat pintu
	var b: Vector3 = world.locations["Apartemen"]
	main.day_night.hour = 11.0
	main.day_night.skip_hours(0.0)
	player.teleport(Vector3(b.x, 0.1, b.z + 8.0), 0.0)
	player.apply_look(Vector2(0.0, 0.1))
	await get_tree().create_timer(0.4).timeout
	await _shot("interior")
	# Kota dari luar
	player.teleport(world.spawn_position, 0.0)
	player.apply_look(Vector2(0.0, -0.1))
	await get_tree().create_timer(0.4).timeout
	await _shot("kota")
	# Desktop
	main.desktop.boot_speed = 50.0
	player.teleport(Vector3(base.x, 0.1, base.z + 2.2), 0.0)
	main._enter_desk(st)
	await get_tree().create_timer(4.0).timeout
	var d: Desktop = main.desktop
	d.open_app("terminal")
	d.open_app("sysmon")
	d.open_app("files")
	await get_tree().create_timer(3.0).timeout
	var term: OSApp = d.get_app("terminal")
	for c in ["neofetch", "ls", "ps"]:
		term._submit(c)
	await get_tree().create_timer(0.6).timeout
	await _shot("desktop")
	d.close_all_windows()
	d.open_app("browser")
	d.open_app("taskman")
	d.open_app("hwmon")
	await get_tree().create_timer(3.0).timeout
	await _shot("desktop2")
	get_tree().quit()
