class_name Mats
extends RefCounted
## Perpustakaan material PBR (albedo + normal, triplanar dunia) dan material khusus.
## Tekstur dibuat oleh tools/gen_textures.py.

const TEX := "res://assets/textures/"

const NORMAL_MULT := {"plaster": 0.3, "concrete": 0.45, "paving": 0.5, "gravel": 0.5,
		"fabric": 0.6, "asphalt": 0.8, "wood": 0.7, "tile": 0.6, "leaf": 0.7}

static var _cache := {}


## Material bertekstur. `tile_m` = ukuran satu ubin tekstur dalam meter.
static func pbr(tex: String, tint := Color.WHITE, tile_m := 4.0, rough := 0.85,
		metal := 0.0, normal_scale := 1.0) -> StandardMaterial3D:
	var key := "%s|%s|%s|%s|%s|%s" % [tex, tint.to_html(), tile_m, rough, metal, normal_scale]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(TEX + tex + "_a.png")
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_texture = load(TEX + tex + "_n.png")
	m.normal_scale = normal_scale * float(NORMAL_MULT.get(tex, 1.0))
	m.roughness = rough
	m.metallic = metal
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / tile_m
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache[key] = m
	return m


## Material polos (tanpa tekstur).
static func flat(color: Color, rough := 0.7, metal := 0.0) -> StandardMaterial3D:
	return Geo.mat(color, rough, metal)


## Kaca gelap reflektif (memantulkan langit).
static func glass(tint := Color(0.10, 0.17, 0.24)) -> StandardMaterial3D:
	return Geo.mat(tint, 0.06, 0.85)


## Material emisif (lampu, layar, LED). Tidak di-cache bersama agar bisa diatur.
static func emissive(color: Color, energy := 2.0) -> StandardMaterial3D:
	var key := "emit|%s|%s" % [color.to_html(), energy]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color.darkened(0.6)
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	_cache[key] = m
	return m


## Material poster (gambar tekstur biasa, UV normal).
static func poster(index: int) -> StandardMaterial3D:
	var key := "poster%d" % index
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(TEX + "poster%d.png" % (index % 3))
	m.roughness = 0.6
	_cache[key] = m
	return m


## Kaca jendela tembus pandang (untuk jendela asli apartemen).
static func pane() -> StandardMaterial3D:
	if _cache.has("pane"):
		return _cache["pane"]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.62, 0.8, 0.95, 0.16)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.05
	m.metallic = 0.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_cache["pane"] = m
	return m
