extends Node3D
## Titik masuk game (Tahap 1): merakit dunia, pemain, HUD, kontrol sentuh, menu,
## siklus siang-malam, dan simpan/muat otomatis.

const AUTOSAVE_INTERVAL := 30.0

var world: CityWorld
var player: Player
var day_night: DayNightCycle
var hud: Hud
var touch: TouchControls
var menu: PauseMenu
var desktop: Desktop
var pc := PCState.new()

var _paused := false
var _at_desk := false
var _touch_enabled := false
var _autosave_left := AUTOSAVE_INTERVAL


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # agar menu bisa dibuka saat tree dijeda
	_touch_enabled = DisplayServer.is_touchscreen_available() or OS.get_cmdline_args().has("--touch")
	_build_environment()

	world = CityWorld.new()
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	world.build()

	player = Player.new()
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(player)
	player.respawn_position = world.spawn_position
	player.teleport(world.spawn_position, world.spawn_yaw)

	_build_ui()
	var station := world.computer_station
	station.pc = pc
	station.use_requested.connect(_enter_desk)
	pc.powered_changed.connect(station.set_powered)
	load_game()
	if not _touch_enabled:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _build_environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.process_mode = Sky.PROCESS_MODE_REALTIME
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.04
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.12
	env.fog_enabled = true
	env.fog_density = 0.0012
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 90.0
	sun.shadow_bias = 0.08
	sun.shadow_normal_bias = 3.0
	sun.directional_shadow_blend_splits = true
	add_child(sun)

	day_night = DayNightCycle.new()
	day_night.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(day_night)
	day_night.setup(sun, env)
	day_night.add_clouds(self)


func _build_ui() -> void:
	hud = Hud.new()
	add_child(hud)
	touch = TouchControls.new()
	hud.root.add_child(touch)
	touch.visible = _touch_enabled
	touch.process_mode = Node.PROCESS_MODE_PAUSABLE
	player.touch_controls = touch
	touch.look.connect(player.apply_look)
	touch.interact_pressed.connect(player.try_interact)
	touch.view_pressed.connect(player.toggle_view)
	touch.menu_pressed.connect(toggle_menu)
	player.prompt_changed.connect(_on_prompt_changed)
	player.view_changed.connect(hud.set_crosshair_visible)
	hud.set_crosshair_visible(player.first_person)

	desktop = Desktop.new()
	add_child(desktop)
	desktop.clock_provider = func() -> String:
		return "Hari %d  %s" % [day_night.day, day_night.time_string()]
	desktop.exit_requested.connect(_leave_desk)

	menu = PauseMenu.new()
	add_child(menu)
	menu.resume_requested.connect(toggle_menu)
	menu.advance_time_requested.connect(func() -> void: day_night.skip_hours(3.0))
	menu.save_requested.connect(func() -> void:
		menu.set_status("Game tersimpan." if save_game() else "Gagal menyimpan."))


func _on_prompt_changed(text: String) -> void:
	hud.set_prompt(text)
	touch.interact_ready = text != ""


func _process(delta: float) -> void:
	hud.set_clock(day_night.day, day_night.time_string())
	if _paused:
		return
	_autosave_left -= delta
	if _autosave_left <= 0.0:
		_autosave_left = AUTOSAVE_INTERVAL
		save_game()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("menu"):
		if _at_desk:
			desktop.close_session()
		else:
			toggle_menu()


func _enter_desk(station: ComputerStation) -> void:
	if _at_desk or _paused:
		return
	_at_desk = true
	player.input_enabled = false
	player.sit_at(station.seat.global_position, 0.0)
	hud.root.visible = false
	touch.release_all()
	touch.visible = false
	if not _touch_enabled:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	desktop.open_session(pc)


func _leave_desk() -> void:
	if not _at_desk:
		return
	_at_desk = false
	player.stand_up()
	player.input_enabled = true
	hud.root.visible = true
	touch.visible = _touch_enabled and not _paused
	if not _touch_enabled:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func toggle_menu() -> void:
	_paused = not _paused
	get_tree().paused = _paused
	touch.release_all()
	touch.visible = _touch_enabled and not _paused
	player.input_enabled = not _paused
	if _paused:
		menu.open()
	else:
		menu.close()
	if not _touch_enabled:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if _paused else Input.MOUSE_MODE_CAPTURED


func save_game() -> bool:
	return SaveGame.save({
		"day": day_night.day,
		"hour": day_night.hour,
		"player": player.get_state(),
		"pc": pc.to_dict(),
	})


func load_game() -> void:
	var data := SaveGame.load_data()
	if data.is_empty():
		return
	day_night.day = int(data.get("day", 1))
	day_night.hour = clampf(float(data.get("hour", 9.0)), 0.0, 23.99)
	day_night.skip_hours(0.0)
	var pc_data: Variant = data.get("pc")
	if pc_data is Dictionary:
		pc.from_dict(pc_data)
	var state: Variant = data.get("player")
	if state is Dictionary and not _at_desk:
		player.apply_state(state)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if player != null and day_night != null:
			save_game()
