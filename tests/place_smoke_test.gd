extends SceneTree
## Converts tests/fixtures/place.rbxlx, then plays the new project and checks it.
## Folders after -- are searched for more Roblox files. Each one must convert and open, with every instance in it.

const Converter := preload("res://scripts/place/place_converter.gd")
var _failures := 0

func _initialize() -> void: _run.call_deferred()

func _fail(message: String) -> void: _failures += 1; printerr("FAILED: " + message)

func _run() -> void:
	var base := ProjectSettings.globalize_path("user://place_test/")
	var out := base + "main"
	_empty(out)
	var c := Converter.new()
	var problem: String = await c.run(root, ProjectSettings.globalize_path("res://tests/fixtures/place.rbxlx"), out)
	if problem != "": _fail(problem)
	else:
		DirAccess.copy_absolute(ProjectSettings.globalize_path("res://tests/place_check.gd"), out + "/place_check.gd")
		_play(out, ["--script", "res://place_check.gd"], "the test place")
	# never writes over somebody's files
	DirAccess.make_dir_recursive_absolute(base + "taken")
	FileAccess.open(base + "taken/mine.txt", FileAccess.WRITE).store_string("mine")
	if await Converter.new().run(root, ProjectSettings.globalize_path("res://tests/fixtures/place.rbxlx"), base + "taken") == "": _fail("it wrote into a folder with other files")
	for folder in OS.get_cmdline_user_args():
		for f in _files(folder):
			_empty(base + "other")
			var o := Converter.new()
			problem = await o.run(root, f, base + "other")
			if problem != "": _fail("%s: %s" % [f, problem]); continue
			if o.made.instances != o.r.cls.size(): _fail("%s: %d of %d instances" % [f, o.made.instances, o.r.cls.size()])
			_play(base + "other", ["--quit-after", "5"], f)
			print("ok ", f)
	if _failures == 0: print("Place smoke test passed.")
	quit(0 if _failures == 0 else 1)

func _play(path: String, how: Array, name: String) -> void:
	var said := []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", path] + how, said, true)
	if code != 0 or said[0].contains("ERROR"): _fail("%s does not play well (%d):\n%s" % [name, code, said[0]])

func _files(folder: String) -> PackedStringArray:
	var o := PackedStringArray()
	for f in DirAccess.get_files_at(folder): if f.get_extension() in ["rbxl", "rbxlx", "rbxm", "rbxmx"]: o.append(folder.path_join(f))
	for d in DirAccess.get_directories_at(folder): o.append_array(_files(folder.path_join(d)))
	return o

func _empty(path: String) -> void:
	var d := DirAccess.open(path)
	if d == null: return
	d.include_hidden = true
	for n in d.get_directories(): _empty(path.path_join(n)); d.remove(n)
	for f in d.get_files(): d.remove(f)
