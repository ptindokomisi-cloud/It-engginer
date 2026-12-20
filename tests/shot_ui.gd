extends Node
## Tangkapan layar HUD + kontrol sentuh pada ukuran tertentu.
## xvfb-run -a godot --path . --rendering-method gl_compatibility --resolution 1792x828 res://tests/shot_ui.tscn -- nama

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(main)
	await get_tree().create_timer(0.5).timeout
	var ap: Vector3 = main.world.locations["Apartemen"]
	main.player.teleport(Vector3(ap.x + 1.0, 0.1, ap.z + 4.5), 0.4)
	main.touch.visible = true
	main.touch.interact_ready = true
	await get_tree().create_timer(0.6).timeout
	for i in 3:
		await get_tree().process_frame
	var args := OS.get_cmdline_user_args()
	var tag: String = args[0] if args.size() > 0 else "ui"
	get_viewport().get_texture().get_image().save_png("/tmp/ui_%s.png" % tag)
	print("saved ui_", tag)
	get_tree().quit()
