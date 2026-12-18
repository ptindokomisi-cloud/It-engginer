class_name OSApp
extends Control
## Kelas dasar aplikasi ITOS. Setiap aplikasi dihosting di dalam OSWindow.
## `desktop` bertipe Node (bukan Desktop) untuk menghindari referensi melingkar.

var pc: PCState
var desktop: Node
var app_title := "Aplikasi"
var default_size := Vector2(640, 420)


func setup(p_pc: PCState, p_desktop: Node) -> void:
	pc = p_pc
	desktop = p_desktop
	_build()


func _build() -> void:
	pass


## Argumen peluncuran (mis. {"path": "..."} untuk Editor).
func open_args(_args: Dictionary) -> void:
	pass


## Dipanggil 2x per detik selama jendela terlihat.
func on_tick() -> void:
	pass


func on_close() -> void:
	pass
