class_name UiUtil
extends RefCounted
## Utilitas UI bersama.


## Area aman (di luar notch/home indicator) dalam koordinat viewport virtual.
static func safe_rect(vp: Viewport) -> Rect2:
	var full := Rect2(Vector2.ZERO, vp.get_visible_rect().size)
	if not OS.has_feature("mobile"):
		return full
	var win := Vector2(DisplayServer.window_get_size())
	if win.x <= 0.0 or win.y <= 0.0:
		return full
	var safe := Rect2(DisplayServer.get_display_safe_area())
	if safe.size.x <= 0.0 or safe.size.y <= 0.0:
		return full
	var s := full.size / win
	var r := Rect2(safe.position * s, safe.size * s).intersection(full)
	return r if r.has_area() else full
