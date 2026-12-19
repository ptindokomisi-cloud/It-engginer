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
	_check(dn.sun.visible and dn.sun.light_energy > 0.8, "siang: matahari terang")
	dn.hour = 0.0
	dn.skip_hours(0.0)
	_check(dn.sun.light_energy < 0.4 and dn.sun.light_color.b > dn.sun.light_color.r, "malam: cahaya bulan redup kebiruan")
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

	print("== Tahap 2: berkas virtual")
	var fs := VirtualFS.new()
	_check(fs.normalize("../x/./y", "/home/engineer") == "/home/x/y", "normalisasi jalur")
	_check(fs.normalize("~/Dokumen", "/") == "/home/engineer/Dokumen", "tilde = beranda")
	_check(fs.make_dir("/home/engineer/Proyek") == "" and fs.is_dir("/home/engineer/Proyek"), "mkdir")
	_check(fs.write_file("/home/engineer/Proyek/a.txt", "halo") == ""
			and fs.read_file("/home/engineer/Proyek/a.txt") == "halo", "tulis dan baca file")
	_check(fs.write_file("/home/engineer/Proyek/a.txt", "!", true) == ""
			and fs.read_file("/home/engineer/Proyek/a.txt") == "halo!", "append file")
	_check(fs.write_file("/etc/x", "a") != "" and fs.remove("/etc/hostname") != "", "area sistem dilindungi")
	_check(fs.remove("/home/engineer/Proyek") != "" and fs.remove("/home/engineer/Proyek", true) == ""
			and not fs.exists("/home/engineer/Proyek"), "hapus folder butuh -r")
	var fs2 := VirtualFS.new()
	fs.write_file("/home/engineer/simpan.txt", "data")
	fs2.from_dict(fs.to_dict())
	_check(fs2.read_file("/home/engineer/simpan.txt") == "data", "serialisasi berkas virtual")

	print("== Tahap 2: state PC")
	var pc2 := PCState.new()
	pc2.power_on()
	_check(pc2.powered and pc2.processes.size() == 5, "PC menyala dengan 5 proses sistem")
	var tpid := pc2.spawn("uji", 30.0, 200.0)
	for i in 6:
		pc2.tick(0.5)
	_check(pc2.cpu_usage > 10.0 and pc2.ram_used_mb > 600.0 and pc2.history_cpu.size() == 6, "beban CPU/RAM mengikuti proses")
	_check(pc2.kill(tpid) and not pc2.kill(tpid), "kill proses")
	pc2.power_off()
	_check(not pc2.powered and pc2.processes.is_empty(), "PC mati")

	print("== Tahap 2: meja komputer & boot")
	var desktop: Desktop = main.desktop
	desktop.boot_speed = 50.0
	var station: ComputerStation = world.computer_station
	_check(station != null, "meja komputer ada di apartemen")
	var base := station.global_position
	player.teleport(Vector3(base.x, 0.1, base.z + 2.2), 0.0)
	player._pitch = -0.2
	player._head.rotation.x = -0.2
	await _wait(0.3)
	_check(player._prompt == "Nyalakan komputer", "membidik meja: '%s'" % player._prompt)
	player.try_interact()
	_check(main._at_desk and desktop.visible and not player.input_enabled and player.is_seated(), "duduk di meja, kontrol dunia mati")
	await _wait(1.0)
	_check(main.pc.powered and desktop.is_session_ready(), "PC selesai boot")
	_check(station._screen_mat.emission_energy_multiplier > 0.5, "layar monitor 3D menyala")

	print("== Tahap 2: aplikasi ITOS")
	for id in Desktop.APP_ORDER:
		_check(desktop.open_app(id) != null, "buka aplikasi '%s'" % id)
	await _wait(1.3)
	_check(desktop.window_count() == 7, "7 jendela terbuka bersamaan")
	_check(main.pc.processes.size() == 12, "tiap jendela = 1 proses (ada %d)" % main.pc.processes.size())
	_check(main.pc.cpu_usage > 3.0, "beban CPU naik karena aplikasi")

	print("== Tahap 2: terminal")
	var term: OSApp = desktop.get_app("terminal")
	_check(term.run_command("pwd") == "/home/engineer", "pwd")
	_check(term.run_command("ls").contains("Dokumen/"), "ls")
	_check(term.run_command("mkdir proyek") == "" and term.run_command("ls").contains("proyek/"), "mkdir")
	_check(term.run_command("cd proyek") == "" and term.run_command("pwd") == "/home/engineer/proyek", "cd")
	_check(term.run_command("echo halo dunia > a.txt") == "" and term.run_command("cat a.txt") == "halo dunia", "echo > file, cat")
	_check(term.run_command("echo baris2 >> a.txt") == "" and term.run_command("cat a.txt").contains("baris2"), "echo >> append")
	_check(term.run_command("echo \"a  b\"") == "a  b", "tanda kutip")
	_check(term.run_command("cd ..") == "" and term.run_command("rm proyek").contains("direktori"), "rm tanpa -r ditolak")
	_check(term.run_command("rm -r proyek") == "" and not term.run_command("ls").contains("proyek"), "rm -r")
	_check(term.run_command("cat /etc/hostname").begins_with("engineer-pc"), "cat file sistem")
	_check(term.run_command("rm /etc/hostname").contains("izin ditolak"), "rm area sistem ditolak")
	_check(term.run_command("ps").contains("systemd") and term.run_command("ps").contains("Terminal"), "ps menampilkan proses nyata")
	_check(term.run_command("neofetch").contains("4 core"), "neofetch")
	_check(term.run_command("ping localhost").contains("0% hilang") and term.run_command("ping 8.8.8.8").contains("tidak terjangkau"), "ping")
	_check(term.run_command("kill 1").contains("sistem"), "kill proses sistem ditolak")
	_check(term.run_command("kill 99999").contains("tidak ditemukan"), "kill pid tidak ada")
	_check(term.run_command("abc").contains("tidak ditemukan"), "perintah tidak dikenal")
	var edit_pid: int = -1
	for proc in main.pc.processes:
		if proc["name"] == "Editor Teks":
			edit_pid = proc["pid"]
	_check(term.run_command("kill %d" % edit_pid).contains("dihentikan") and desktop.window_count() == 6, "kill menutup jendela aplikasi")

	print("== Tahap 2: berkas, editor, browser")
	var files: OSApp = desktop.get_app("files")
	files._navigate("/home/engineer/Dokumen")
	_check(files._entries.size() >= 1 and files._entries[0]["name"] == "catatan.txt", "Berkas menelusuri Dokumen")
	files._list.select(0)
	files._open_selected()
	_check(desktop.get_app("editor") != null, "Berkas membuka file di Editor")
	var editor: OSApp = desktop.get_app("editor")
	_check(editor._text.text.contains("Catatan engineer"), "Editor memuat isi file")
	editor._text.text = "ubah dari editor"
	editor._save()
	_check(main.pc.vfs.read_file("/home/engineer/Dokumen/catatan.txt") == "ubah dari editor", "Editor menyimpan ke berkas virtual")
	var browser: OSApp = desktop.get_app("browser")
	_check(browser.navigate("itnet://toko") and browser.current_url() == "itnet://toko", "browser membuka itnet://toko")
	_check(not browser.navigate("itnet://tidakada") and not browser.navigate("https://contoh.com"), "404 dan tanpa internet")
	browser._step(-1)
	_check(browser.current_url() == "itnet://tidakada", "tombol mundur ke halaman sebelumnya")
	browser._step(-1)
	browser._step(-1)
	_check(browser.current_url() == "itnet://home" and browser._back.disabled, "mundur sampai awal, tombol mati")
	browser._step(1)
	_check(browser.current_url() == "itnet://toko", "tombol maju bekerja")
	var taskman: OSApp = desktop.get_app("taskman")
	_check(taskman._items.size() == main.pc.processes.size(), "Task Manager menampilkan semua proses")
	var sysmon: OSApp = desktop.get_app("sysmon")
	_check(sysmon._cpu_graph.values.size() > 0, "Monitor Sistem punya riwayat CPU")

	print("== Tahap 2: jendela & sesi")
	var before := desktop.window_count()
	desktop.close_window_for(desktop.get_app("files"))
	_check(desktop.window_count() == before - 1, "menutup jendela")
	desktop.close_all_windows()
	_check(desktop.window_count() == 0 and main.pc.processes.size() == 5, "semua jendela ditutup, proses aplikasi hilang")
	desktop.close_session()
	_check(not main._at_desk and player.input_enabled and not player.is_seated(), "berdiri dari meja: kontrol kembali")
	_check(main.pc.powered and station._screen_mat.emission_energy_multiplier > 0.5, "PC tetap menyala saat ditinggal")
	player.teleport(Vector3(base.x, 0.1, base.z + 2.2), 0.0)
	await _wait(0.3)
	_check(player._prompt == "Gunakan komputer", "prompt berubah saat PC menyala")
	player.try_interact()
	await _wait(0.2)
	_check(desktop.is_session_ready() and desktop.window_count() == 0, "kembali ke meja tanpa boot ulang")
	desktop.request_power("off")
	await _wait(1.0)
	_check(not main.pc.powered and not main._at_desk and station._screen_mat.emission_energy_multiplier < 0.1, "Matikan: PC mati, berdiri, layar padam")
	player.teleport(Vector3(base.x, 0.1, base.z + 2.2), 0.0)
	await _wait(0.3)
	player.try_interact()
	desktop.request_power("restart")
	await _wait(1.5)
	_check(main.pc.powered and desktop.is_session_ready(), "Mulai ulang: PC menyala lagi")
	desktop.close_session()

	print("== Menu & simpan")
	main.toggle_menu()
	_check(get_tree().paused and main.menu.visible and not player.input_enabled, "menu jeda membekukan game")
	main.toggle_menu()
	_check(not get_tree().paused and not main.menu.visible and player.input_enabled, "menu ditutup, game lanjut")
	var pos_saved := player.global_position
	main.pc.vfs.write_file("/home/engineer/uji-simpan.txt", "persisten")
	_check(main.save_game() and SaveGame.has_save(), "simpan game berhasil")
	player.teleport(Vector3(0.0, 1.0, 0.0))
	main.load_game()
	_check(player.global_position.distance_to(pos_saved) < 0.05, "muat game memulihkan posisi")
	main.pc.vfs.remove("/home/engineer/uji-simpan.txt")
	main.load_game()
	_check(main.pc.vfs.read_file("/home/engineer/uji-simpan.txt") == "persisten", "muat game memulihkan berkas virtual")
	SaveGame.delete_save()

	print(" ")
	if _failures == 0:
		print("SEMUA TES LOLOS")
	else:
		printerr("%d TES GAGAL" % _failures)
	get_tree().quit(_failures)
