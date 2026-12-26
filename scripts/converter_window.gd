extends Control
## The window you get when you press Play in this project: pick or drop a Roblox file, get a Godot project.

const Converter := preload("res://scripts/place/place_converter.gd")

var _pick := Button.new()
var _more := Button.new()
var _show := Button.new()
var _said := Label.new()
var _report := TextEdit.new()
var _assets := ""
var _out := ""
var _busy := false

func _ready() -> void:
	var back := ColorRect.new()
	back.color = Color(.09, .1, .12)
	back.set_anchors_preset(PRESET_FULL_RECT)
	add_child(back)
	var edge := MarginContainer.new()
	edge.set_anchors_preset(PRESET_FULL_RECT)
	for s in ["left", "right", "top", "bottom"]: edge.add_theme_constant_override("margin_" + s, 32)
	add_child(edge)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	edge.add_child(box)
	var title := Label.new()
	title.text = "Roblox to Godot"
	title.add_theme_font_size_override("font_size", 30)
	box.add_child(title)
	_said.text = "Pick a .rbxl, .rbxlx, .rbxm or .rbxmx file, or drop it here. The Godot project is made next to it."
	_said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_said)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	_pick.text = "Pick a Roblox file"
	_pick.pressed.connect(func(): DisplayServer.file_dialog_show("Pick a Roblox file", "", "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, ["*.rbxl,*.rbxlx,*.rbxm,*.rbxmx;Roblox files"], _picked))
	_more.text = "Folder with downloaded assets (optional)"
	_more.pressed.connect(func(): DisplayServer.file_dialog_show("Folder with files called <asset id>.png, .mesh or .rbxm", "", "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_DIR, [], _picked_assets))
	_show.text = "Show the project"
	_show.visible = false
	_show.pressed.connect(func(): OS.shell_show_in_file_manager(_out.path_join("project.godot")))
	for b in [_pick, _more, _show]: row.add_child(b)
	_report.editable = false
	_report.size_flags_vertical = SIZE_EXPAND_FILL
	_report.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	box.add_child(_report)
	get_window().title = "Roblox to Godot"
	get_window().files_dropped.connect(func(files: PackedStringArray): convert_now(files[0]))

func _picked(ok: bool, paths: PackedStringArray, _filter: int) -> void: if ok and not paths.is_empty(): convert_now.call_deferred(paths[0])

func _picked_assets(ok: bool, paths: PackedStringArray, _filter: int) -> void:
	if not ok or paths.is_empty(): return
	_assets = paths[0]
	_more.text = "Assets: " + _assets.get_file()

func convert_now(file: String) -> void:
	if _busy: return
	_busy = true
	_pick.disabled = true
	_show.visible = false
	_report.text = ""
	var base := file.get_base_dir().path_join(file.get_file().get_basename() + " Godot")
	_out = base
	var n := 1
	while DirAccess.dir_exists_absolute(_out): n += 1; _out = "%s %d" % [base, n]
	var c := Converter.new()
	c.progress.connect(func(t: String): _said.text = t + " The window can stand still for a while with a big place.")
	var problem: String = await c.run(self, file, _out, _assets)
	if problem != "": _said.text = problem
	else:
		_said.text = "Done. Open this in Godot: " + _out.path_join("project.godot")
		_report.text = FileAccess.get_file_as_string(_out.path_join(Converter.MARK))
		_show.visible = true
	_pick.disabled = false
	_busy = false
