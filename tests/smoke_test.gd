extends Node
## Tes asap otomatis Tahap 1. Jalankan:
##   godot --headless --path . res://tests/smoke_test.tscn
## Exit code = jumlah kegagalan (0 = lolos).

var _failures := 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		print("  OK   ", msg)
	else:
		_failures += 1
		printerr("  FAIL ", msg)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Input.use_accumulated_input = false
	SaveGame.delete_save()
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	var player: Player = main.player
	var world: CityWorld = main.world

	print("== Dunia")
	_check(world.doors.size() == 9, "9 lokasi berpintu (ada %d)" % world.doors.size())
	_check(world.locations.has("Data Center") and world.locations.has("Bengkel PC"),
			"lokasi utama terdaftar")
	_check(InputMap.has_action("interact") and InputMap.has_action("move_forward"),
			"aksi input terdaftar")

	print("== Pemain & fisika")
	for i in 60:
		await get_tree().physics_frame
	_check(player.is_on_floor(), "pemain berdiri di lantai")
	_check(absf(player.global_position.y - 0.02) < 0.1, "tinggi pijakan benar (y=%.3f)" % player.global_position.y)

	Input.action_press("move_forward")
	await _wait(1.6)
	Input.action_release("move_forward")
	var z := player.global_position.z
	var door: Door = world.doors["Apartemen"]
	_check(z > 67.0 and z < 68.6, "berjalan lalu tertahan pintu tertutup (z=%.2f)" % z)
	await _wait(0.2)
	_check(player._prompt == "Buka pintu", "prompt interaksi muncul: '%s'" % player._prompt)

	print("== Interaksi pintu")
	player.try_interact()
	await _wait(0.8)
	_check(door.is_open and absf(door.rotation_degrees.y - Door.OPEN_ANGLE) < 1.0, "pintu terbuka")
	_check(player._prompt == "Tutup pintu", "prompt berubah menjadi tutup")
	Input.action_press("move_forward")
	await _wait(2.0)
	Input.action_release("move_forward")
	_check(player.global_position.z < 64.5, "pemain masuk ke dalam gedung (z=%.2f)" % player.global_position.z)

	print("== Kamera")
	var yaw_before := player.rotation.y
	player.apply_look(Vector2(0.5, 0.2))
	_check(absf(player.rotation.y - yaw_before) > 0.4, "swipe memutar kamera")
	player.toggle_view()
	await _wait(0.5)
	_check(not player.first_person and player._arm.spring_length > 3.0, "mode orang ketiga aktif")
	player.toggle_view()
	await _wait(0.5)
	_check(player.first_person and player._arm.spring_length < 0.1, "kembali orang pertama")

	print("== Siang-malam")
	var dn: DayNightCycle = main.day_night
	dn.hour = 12.0
	dn.skip_hours(0.0)
	_check(dn.sun.visible and dn.sun.light_energy > 0.9, "siang: matahari terang")
	dn.hour = 0.0
	dn.skip_hours(0.0)
	_check(not dn.sun.visible, "malam: matahari mati")
	_check(Geo.lamp_material().emission_energy_multiplier > 2.0, "malam: lampu jalan menyala")
	var h0 := dn.hour
	await _wait(0.5)
	_check(dn.hour > h0, "waktu berjalan")

	print("== Grafis")
	Settings.apply_quality(0)
	_check(absf(get_tree().root.scaling_3d_scale - 0.55) < 0.01 and not dn.sun.shadow_enabled, "Low: skala 0.55, tanpa bayangan")
	Settings.apply_quality(3)
	_check(absf(get_tree().root.scaling_3d_scale - 1.0) < 0.01 and dn.sun.shadow_enabled, "Ultra: skala 1.0, bayangan aktif")
	Settings.apply_quality(1)

	print("== Kontrol sentuh")
	var touch: TouchControls = main.touch
	touch.visible = true
	var looks := [0]
	var interacts := [0]
	touch.look.connect(func(_d: Vector2) -> void: looks[0] += 1)
	touch.interact_pressed.connect(func() -> void: interacts[0] += 1)
	var t := InputEventScreenTouch.new()
	t.index = 0
	t.pressed = true
	t.position = Vector2(200.0, 500.0)
	touch._input(t)
	var d := InputEventScreenDrag.new()
	d.index = 0
	d.position = Vector2(260.0, 440.0)
	d.relative = Vector2(60.0, -60.0)
	touch._input(d)
	_check(touch.move_vector.length() > 0.3 and touch.move_vector.y < 0.0 and touch.move_vector.x > 0.0,
			"joystick menghasilkan vektor gerak %s" % touch.move_vector)
	var t2 := InputEventScreenTouch.new()
	t2.index = 1
	t2.pressed = true
	t2.position = Vector2(900.0, 300.0)
	touch._input(t2)
	var d2 := InputEventScreenDrag.new()
	d2.index = 1
	d2.position = Vector2(1000.0, 300.0)
	d2.relative = Vector2(100.0, 0.0)
	touch._input(d2)
	_check(looks[0] == 1, "geser layar memicu look")
	var t3 := InputEventScreenTouch.new()
	t3.index = 2
	t3.pressed = true
	t3.position = touch._buttons["interact"]["center"]
	touch._input(t3)
	_check(interacts[0] == 1, "tombol AKSI bekerja saat joystick ditahan (multitouch)")
	for idx in 3:
		var up := InputEventScreenTouch.new()
		up.index = idx
		up.pressed = false
		touch._input(up)
	_check(touch.move_vector == Vector2.ZERO, "joystick kembali nol saat dilepas")
	touch.visible = false

	print("== Menu & simpan")
	main.toggle_menu()
	_check(get_tree().paused and main.menu.visible and not player.input_enabled, "menu jeda membekukan game")
	main.toggle_menu()
	_check(not get_tree().paused and not main.menu.visible and player.input_enabled, "menu ditutup, game lanjut")
	var pos_saved := player.global_position
	_check(main.save_game() and SaveGame.has_save(), "simpan game berhasil")
	player.teleport(Vector3(0.0, 1.0, 0.0))
	main.load_game()
	_check(player.global_position.distance_to(pos_saved) < 0.05, "muat game memulihkan posisi")
	SaveGame.delete_save()

	print(" ")
	if _failures == 0:
		print("SEMUA TES LOLOS")
	else:
		printerr("%d TES GAGAL" % _failures)
	get_tree().quit(_failures)
