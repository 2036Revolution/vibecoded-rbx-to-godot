extends SceneTree
## Makes a small .rbxm with unions in it, converts it, and checks the volume, color and size of the .glb files.

const Convert := preload("res://scripts/convert_unions.gd")
const Builder := preload("res://scripts/unions/union_builder.gd")
const DIR := "user://union_test"
const RED := Color8(255, 0, 0)
const BLUE := Color8(0, 0, 255)

var _failures := 0

func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures += 1
		push_error("FAILED: " + message)

func _initialize() -> void:
	create_timer(60).timeout.connect(quit.bind(1))          # a script error must not hang CI
	_run.call_deferred()

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(DIR + "/assets")
	for f in DirAccess.get_files_at(DIR): DirAccess.remove_absolute(DIR + "/" + f)
	var block := _part("Part", Vector3(4, 4, 4), Vector3.ZERO, RED)
	var hole := _part("Part", Vector3(2, 6, 2), Vector3.ZERO, BLUE)
	var holed := _model([block, _group("NegateOperation", Vector3(2, 6, 2), Vector3.ZERO, _model([hole]))])
	# Inside a second layer. The plug must fill the hole again: a negative only cuts its own layer.
	var plugged := _model([_group("UnionOperation", Vector3(4, 4, 4), Vector3.ZERO, holed), _part("Part", Vector3(2, 4, 2), Vector3.ZERO, BLUE)])
	var overlap := _model([block, _part("Part", Vector3(4, 4, 4), Vector3(3, 0, 0), RED)])
	var wedge := _model([_part("WedgePart", Vector3(2, 2, 2), Vector3.ZERO, RED), _part("Part", Vector3(2, 2, 2), Vector3(0, -2, 0), RED)])
	var big := _group("UnionOperation", Vector3(4, 4, 4), Vector3(9, 0, 0), holed)
	big.props.size = [14, Vector3(8, 4, 4)]
	var painted := _group("UnionOperation", Vector3(4, 4, 4), Vector3.ZERO, holed)
	painted.props.UsePartColor = [2, true]
	painted.props.Color3uint8 = [26, BLUE]
	var away := _group("UnionOperation", Vector3(4, 4, 4), Vector3.ZERO, PackedByteArray())
	away.props.AssetId = [1, "rbxassetid://123".to_utf8_buffer()]
	var lost: Dictionary = away.duplicate(true)
	lost.props.AssetId = [1, "rbxassetid://456".to_utf8_buffer()]
	_store(DIR + "/assets/123.rbxm", _model([_group("PartOperationAsset", Vector3.ONE, Vector3.ZERO, holed)]))
	var all := [
		_group("UnionOperation", Vector3(4, 4, 4), Vector3(1, 2, 3), holed),
		_group("UnionOperation", Vector3(4, 4, 4), Vector3(5, 6, 7), holed),
		_group("UnionOperation", Vector3(4, 4, 4), Vector3.ZERO, plugged),
		_group("IntersectOperation", Vector3(1, 4, 4), Vector3.ZERO, overlap),
		_group("UnionOperation", Vector3(2, 4, 2), Vector3.ZERO, wedge),
		big, painted, away, lost]
	_store(DIR + "/model.rbxm", _model(all))

	var done: Dictionary = await Convert.convert_file(root, DIR + "/model.rbxm", DIR, DIR + "/assets")
	_check(not done.has("error"), str(done.get("error", "")))
	var u: Array = done.get("unions", [])
	_check(u.size() == all.size(), "every union is listed")
	if u.size() == all.size():
		var want := [48.0, 48.0, 64.0, 16.0, 12.0, 96.0, 48.0, 48.0]
		for i in want.size():
			_check(u[i].has("file"), "union %d is converted: %s" % [i, u[i].get("error", "")])
			if not u[i].has("file"): continue
			var m := _load(DIR + "/" + u[i].file)
			var got := Builder.volume(Builder._triangles(m).v)
			_check(absf(got - want[i]) < want[i] * .005, "union %d has volume %.2f, not %.2f" % [i, want[i], got])
		_check(u[0].get("file") == u[1].get("file"), "the same union is only built once")
		_check(u[1].position == [5.0, 6.0, 7.0], "the position is kept")
		_check(_colors(DIR + "/" + u[0].get("file", "")) == ["ff0000"], "a cut shows the color of the part")
		_check(_colors(DIR + "/" + u[2].get("file", "")) == ["0000ff", "ff0000"], "pieces keep their own colors")
		_check(_colors(DIR + "/" + u[6].get("file", "")) == ["0000ff"], "UsePartColor paints the whole union")
		_check(_load(DIR + "/" + u[5].get("file", "")).get_aabb().size.is_equal_approx(Vector3(8, 4, 4)), "a resized union keeps its new size")
		_check(str(u[8].get("error", "")).contains("456"), "a missing asset is reported, not guessed")
	if _failures == 0: print("Union smoke test passed.")
	quit(0 if _failures == 0 else 1)

func _load(path: String) -> ArrayMesh:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(path, state) != OK or state.get_meshes().is_empty(): return ArrayMesh.new()
	return state.get_meshes()[0].mesh.get_mesh()

func _colors(path: String) -> Array:
	var m := _load(path)
	var o := []
	for s in m.get_surface_count(): o.append((m.surface_get_material(s) as StandardMaterial3D).albedo_color.to_html(false))
	o.sort()
	return o

# ---------------------------------------------------------------- a small .rbxm writer, one type block per instance

func _part(cls: String, size: Vector3, at: Vector3, color: Color) -> Dictionary:
	return {"cls": cls, "props": {"Name": [1, cls.to_utf8_buffer()], "size": [14, size], "CFrame": [16, at], "Color3uint8": [26, color]}}

func _group(cls: String, size: Vector3, at: Vector3, pieces: PackedByteArray) -> Dictionary:
	var g := _part(cls, size, at, RED)
	g.props.InitialSize = [14, size]
	g.props.ChildData = [1, pieces]
	return g

func _store(path: String, b: PackedByteArray) -> void: FileAccess.open(path, FileAccess.WRITE).store_buffer(b)

func _u32(n: int) -> PackedByteArray:
	var b := PackedByteArray([0, 0, 0, 0])
	b.encode_u32(0, n)
	return b

func _text(b: PackedByteArray) -> PackedByteArray: return _u32(b.size()) + b

func _swapped(n: int) -> PackedByteArray:
	var b := _u32(n)
	b.reverse()
	return b

func _float(f: float) -> PackedByteArray:
	var b := PackedByteArray([0, 0, 0, 0])
	b.encode_float(0, f)
	var n := b.decode_u32(0)
	return _swapped(((n << 1) & 0xFFFFFFFF) | (n >> 31))

func _chunk(tag: String, body: PackedByteArray) -> PackedByteArray:
	var t := tag.to_ascii_buffer()
	t.resize(4)
	return t + _u32(0) + _u32(body.size()) + _u32(0) + body

func _model(list: Array) -> PackedByteArray:
	var o := "<roblox!".to_ascii_buffer() + PackedByteArray([0x89, 0xFF, 13, 10, 0x1A, 10, 0, 0]) + _u32(list.size()) + _u32(list.size()) + _u32(0) + _u32(0)
	for i in list.size(): o += _chunk("INST", _u32(i) + _text(list[i].cls.to_ascii_buffer()) + PackedByteArray([0]) + _u32(1) + _swapped(i * 2))
	for i in list.size():
		for k in list[i].props:
			var kind: int = list[i].props[k][0]
			var v = list[i].props[k][1]
			var b := _u32(i) + _text(k.to_ascii_buffer()) + PackedByteArray([kind])
			match kind:
				1: b += _text(v)
				2: b.append(int(v))
				14: b += _float(v.x) + _float(v.y) + _float(v.z)
				16: b += PackedByteArray([2]) + _float(v.x) + _float(v.y) + _float(v.z)
				26: b += PackedByteArray([v.r8, v.g8, v.b8])
			o += _chunk("PROP", b)
	return o + _chunk("END", "</roblox>".to_ascii_buffer())
