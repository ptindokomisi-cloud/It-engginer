extends Node
## Autoload "Settings": kualitas grafis dan pemetaan input.

signal quality_changed(level: int)

enum Quality { LOW, MEDIUM, HIGH, ULTRA }

const QUALITY_NAMES: Array[String] = ["Low", "Medium", "High", "Ultra"]
const CONFIG_PATH := "user://settings.cfg"

## Skala render 3D, MSAA, bayangan, ukuran atlas bayangan per level.
const QUALITY_PRESETS: Array[Dictionary] = [
	{"scale": 0.60, "msaa": Viewport.MSAA_DISABLED, "fxaa": true, "shadows": false, "atlas": 1024},
	{"scale": 0.75, "msaa": Viewport.MSAA_DISABLED, "fxaa": true, "shadows": true, "atlas": 2048},
	{"scale": 0.90, "msaa": Viewport.MSAA_2X, "fxaa": true, "shadows": true, "atlas": 2048},
	{"scale": 1.00, "msaa": Viewport.MSAA_4X, "fxaa": true, "shadows": true, "atlas": 4096},
]

var quality: int = Quality.MEDIUM
var shadows_enabled := true


func _ready() -> void:
	_register_inputs()
	if not OS.has_feature("mobile"):
		quality = Quality.HIGH
	_load()
	apply_quality(quality, false)


func apply_quality(level: int, persist := true) -> void:
	quality = clampi(level, 0, QUALITY_PRESETS.size() - 1)
	var preset: Dictionary = QUALITY_PRESETS[quality]
	var vp := get_viewport()
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = float(preset["scale"])
	vp.msaa_3d = int(preset["msaa"]) as Viewport.MSAA
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if preset["fxaa"] else Viewport.SCREEN_SPACE_AA_DISABLED
	shadows_enabled = bool(preset["shadows"])
	RenderingServer.directional_shadow_atlas_set_size(int(preset["atlas"]), true)
	if persist:
		_save()
	quality_changed.emit(quality)


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("graphics", "quality", quality)
	cfg.save(CONFIG_PATH)


func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG_PATH) == OK:
		quality = int(cfg.get_value("graphics", "quality", quality))


func _register_inputs() -> void:
	_bind("move_forward", KEY_W)
	_bind("move_forward", KEY_UP)
	_bind("move_back", KEY_S)
	_bind("move_back", KEY_DOWN)
	_bind("move_left", KEY_A)
	_bind("move_left", KEY_LEFT)
	_bind("move_right", KEY_D)
	_bind("move_right", KEY_RIGHT)
	_bind("run", KEY_SHIFT)
	_bind("interact", KEY_E)
	_bind("toggle_view", KEY_V)
	_bind("menu", KEY_ESCAPE)


func _bind(action: StringName, keycode: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var ev := InputEventKey.new()
	ev.physical_keycode = keycode
	InputMap.action_add_event(action, ev)
