class_name DayNightCycle
extends Node
## Siklus siang-malam: matahari, langit, ambient, kabut, lampu jalan & jendela.

const DAY_TOP := Color(0.22, 0.46, 0.86)
const DAY_HORIZON := Color(0.68, 0.80, 0.92)
const NIGHT_TOP := Color(0.02, 0.04, 0.12)
const NIGHT_HORIZON := Color(0.1, 0.13, 0.26)
const GROUND_DAY := Color(0.30, 0.32, 0.30)
const GROUND_NIGHT := Color(0.02, 0.02, 0.03)
const AMBIENT_DAY := Color(0.66, 0.69, 0.74)
const AMBIENT_NIGHT := Color(0.28, 0.34, 0.55)

## Durasi satu hari dalam game (detik nyata).
@export var day_length_seconds := 600.0

var hour := 9.0
var day := 1
var sun: DirectionalLight3D
var environment: Environment

var _sky: ProceduralSkyMaterial
var _env_timer := 0.0
var _cloud_mat: StandardMaterial3D


func setup(p_sun: DirectionalLight3D, p_env: Environment) -> void:
	sun = p_sun
	environment = p_env
	_sky = environment.sky.sky_material as ProceduralSkyMaterial
	Settings.quality_changed.connect(func(_q: int) -> void: _apply_shadow_setting())
	_apply_shadow_setting()
	_update_sun()
	_update_environment()


func add_clouds(parent: Node) -> void:
	_cloud_mat = StandardMaterial3D.new()
	_cloud_mat.albedo_texture = load("res://assets/textures/clouds.png")
	_cloud_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cloud_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cloud_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_cloud_mat.uv1_scale = Vector3(5.0, 5.0, 1.0)
	_cloud_mat.texture_repeat = true
	var quad := QuadMesh.new()
	quad.size = Vector2(5000.0, 5000.0)
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.material_override = _cloud_mat
	mi.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	mi.position = Vector3(0.0, 260.0, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _process(delta: float) -> void:
	if sun == null:
		return
	if _cloud_mat != null:
		_cloud_mat.uv1_offset.x += delta * 0.0015
	advance(delta * 24.0 / day_length_seconds)
	_env_timer += delta
	if _env_timer >= 0.2:
		_env_timer = 0.0
		_update_environment()


func advance(hours: float) -> void:
	hour += hours
	while hour >= 24.0:
		hour -= 24.0
		day += 1
	_update_sun()


## Lompat waktu (dipakai tombol di menu jeda).
func skip_hours(hours: float) -> void:
	advance(hours)
	_update_environment()


func time_string() -> String:
	return "%02d:%02d" % [int(hour), int(fmod(hour, 1.0) * 60.0)]


func daylight() -> float:
	return smoothstep(-0.05, 0.3, sin((hour - 6.0) / 12.0 * PI))


func _apply_shadow_setting() -> void:
	sun.shadow_enabled = Settings.shadows_enabled


func _update_sun() -> void:
	var dl := daylight()
	if dl > 0.02:
		sun.rotation_degrees = Vector3(-(hour - 6.0) * 15.0, -35.0, 0.0)
		sun.light_energy = lerpf(0.0, 0.85, dl)
		var elevation := clampf(sin((hour - 6.0) / 12.0 * PI) * 2.0, 0.0, 1.0)
		sun.light_color = Color(1.0, 0.78, 0.55).lerp(Color(1.0, 0.98, 0.94), elevation)
	else:
		# Malam: matahari dialihkan menjadi cahaya bulan yang redup kebiruan.
		sun.rotation_degrees = Vector3(-52.0, 140.0, 0.0)
		sun.light_energy = 0.3
		sun.light_color = Color(0.55, 0.68, 1.0)
	sun.visible = true


func _update_environment() -> void:
	var dl := daylight()
	_sky.sky_top_color = NIGHT_TOP.lerp(DAY_TOP, dl)
	_sky.sky_horizon_color = NIGHT_HORIZON.lerp(DAY_HORIZON, dl)
	_sky.ground_horizon_color = _sky.sky_horizon_color
	_sky.ground_bottom_color = GROUND_NIGHT.lerp(GROUND_DAY, dl)
	environment.ambient_light_color = AMBIENT_NIGHT.lerp(AMBIENT_DAY, dl)
	environment.ambient_light_energy = lerpf(0.9, 0.5, dl)
	environment.fog_light_color = _sky.sky_horizon_color
	if _cloud_mat != null:
		_cloud_mat.albedo_color = Color(0.08, 0.09, 0.14).lerp(Color(1, 1, 1), dl)
	for d in get_tree().get_nodes_in_group("lamp_decals"):
		(d as Decal).emission_energy = (1.0 - dl) * 4.0
	Geo.lamp_material().emission_energy_multiplier = (1.0 - dl) * 3.0
	Geo.window_material().emission_energy_multiplier = (1.0 - dl) * 1.2
