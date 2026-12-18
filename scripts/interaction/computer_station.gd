class_name ComputerStation
extends Node3D
## Meja komputer interaktif: meja, monitor, keyboard, tower, kursi.
## Origin = tengah meja di lantai; pemain duduk di `seat` (menghadap -Z).

signal use_requested(station: ComputerStation)

var pc: PCState
var seat: Node3D
var _screen_mat: StandardMaterial3D
var _led_mat: StandardMaterial3D


func build() -> void:
	var wood := Geo.mat(Color(0.55, 0.42, 0.3), 0.7)
	var dark := Geo.mat(Color(0.08, 0.09, 0.11), 0.4, 0.3)
	# Meja
	Geo.box(self, Vector3(2.2, 0.06, 0.9), Vector3(0.0, 0.72, 0.0), wood)
	Geo.box(self, Vector3(0.06, 0.69, 0.85), Vector3(-1.07, 0.345, 0.0), wood)
	Geo.box(self, Vector3(0.06, 0.69, 0.85), Vector3(1.07, 0.345, 0.0), wood)
	# Monitor
	Geo.box(self, Vector3(0.96, 0.58, 0.04), Vector3(0.0, 1.2, -0.2), dark, false)
	Geo.box(self, Vector3(0.1, 0.3, 0.08), Vector3(0.0, 0.9, -0.2), dark, false)
	Geo.box(self, Vector3(0.3, 0.02, 0.2), Vector3(0.0, 0.76, -0.15), dark, false)
	_screen_mat = StandardMaterial3D.new()
	_screen_mat.albedo_color = Color(0.01, 0.01, 0.015)
	_screen_mat.emission_enabled = true
	_screen_mat.emission = Color(0.25, 0.55, 0.95)
	_screen_mat.emission_energy_multiplier = 0.0
	Geo.box(self, Vector3(0.88, 0.5, 0.01), Vector3(0.0, 1.2, -0.175), _screen_mat, false)
	# Keyboard dan mouse
	Geo.box(self, Vector3(0.46, 0.025, 0.16), Vector3(0.0, 0.7625, 0.2), dark, false)
	Geo.box(self, Vector3(0.07, 0.03, 0.11), Vector3(0.38, 0.765, 0.2), dark, false)
	# Tower PC di lantai, LED daya
	Geo.box(self, Vector3(0.22, 0.46, 0.46), Vector3(1.4, 0.23, 0.0), dark)
	_led_mat = StandardMaterial3D.new()
	_led_mat.albedo_color = Color(0.1, 0.1, 0.1)
	_led_mat.emission_enabled = true
	_led_mat.emission = Color(0.2, 1.0, 0.5)
	_led_mat.emission_energy_multiplier = 0.0
	Geo.box(self, Vector3(0.03, 0.03, 0.01), Vector3(1.4, 0.38, 0.235), _led_mat, false)
	# Kursi (tanpa tabrakan agar pemain bisa duduk)
	var seat_mat := Geo.mat(Color(0.12, 0.13, 0.16), 0.8)
	Geo.box(self, Vector3(0.5, 0.06, 0.5), Vector3(0.0, 0.48, 0.85), seat_mat, false)
	Geo.box(self, Vector3(0.5, 0.55, 0.06), Vector3(0.0, 0.8, 1.1), seat_mat, false)
	Geo.box(self, Vector3(0.08, 0.45, 0.08), Vector3(0.0, 0.24, 0.85), dark, false)
	Geo.box(self, Vector3(0.5, 0.04, 0.08), Vector3(0.0, 0.02, 0.85), dark, false)
	# Pemicu interaksi menutupi area monitor dan keyboard.
	InteractProxy.create(self, self, Vector3(1.3, 0.9, 0.6), Vector3(0.0, 1.2, 0.0))
	# Posisi duduk.
	seat = Node3D.new()
	seat.position = Vector3(0.0, 0.0, 0.85)
	add_child(seat)


func get_prompt() -> String:
	if pc == null:
		return ""
	return "Gunakan komputer" if pc.powered else "Nyalakan komputer"


func interact(_player: Node) -> void:
	use_requested.emit(self)


func set_powered(on: bool) -> void:
	_screen_mat.emission_energy_multiplier = 1.3 if on else 0.0
	_screen_mat.albedo_color = Color(0.03, 0.08, 0.14) if on else Color(0.01, 0.01, 0.015)
	_led_mat.emission_energy_multiplier = 2.0 if on else 0.0
