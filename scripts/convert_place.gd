extends SceneTree
## godot --headless --path . --script res://scripts/convert_place.gd -- place.rbxl out_folder [asset_folder]

const Converter := preload("res://scripts/place/place_converter.gd")

func _initialize() -> void: _run.call_deferred()

func _run() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() < 2:
		print("Use: godot --headless --path . --script res://scripts/convert_place.gd -- place.rbxl out_folder [asset_folder]")
		quit(1)
		return
	var c := Converter.new()
	c.progress.connect(func(t): print(t))
	var problem: String = await c.run(root, a[0], a[1], a[2] if a.size() > 2 else "")
	if problem != "": printerr(problem)
	else: print(FileAccess.get_file_as_string(a[1].path_join(Converter.MARK)))
	quit(0 if problem == "" else 1)
