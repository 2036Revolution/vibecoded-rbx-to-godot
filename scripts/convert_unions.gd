extends SceneTree
## Turns the unions in a Roblox model into .glb 3D files (Blender, Godot, and most 3D programs open them).
## godot --headless --path . --script res://scripts/convert_unions.gd -- model.rbxm [out_folder] [asset_folder]
## asset_folder: files called <asset id>.rbxm, for unions whose pieces are stored on Roblox and not in the model.

const Reader := preload("res://scripts/unions/rbx_reader.gd")
const Shapes := preload("res://scripts/unions/rbx_shapes.gd")
const Builder := preload("res://scripts/unions/union_builder.gd")

func _initialize() -> void: _run.call_deferred()

func _run() -> void:
	var a := OS.get_cmdline_user_args()
	if a.is_empty():
		print("Use: godot --headless --path . --script res://scripts/convert_unions.gd -- model.rbxm [out_folder] [asset_folder]")
		quit(1)
		return
	var out := a[1] if a.size() > 1 else a[0].get_basename() + "_unions"
	var done: Dictionary = await convert_file(root, a[0], out, a[2] if a.size() > 2 else "")
	if done.has("error"):
		printerr(done.error)
		quit(1)
		return
	for u in done.unions: print("%s: %s" % [u.path, u.file + " (" + u.check + ")" if u.has("file") else "not converted, " + u.error])
	var good: int = done.unions.filter(func(u): return u.has("file")).size()
	print("%d of %d unions converted. Files and positions: %s" % [good, done.unions.size(), out.path_join("unions.json")])
	quit(0 if good == done.unions.size() else 1)

## {unions: [{path, class, position, rotation, file, check} or {..., error}]} or {error}
static func convert_file(host: Node, file: String, out: String, assets := "") -> Dictionary:
	if Engine.get_version_info().hex < 0x040400: return {"error": "Converting unions needs Godot 4.4 or newer. Older versions cut some unions wrong."}
	if not FileAccess.file_exists(file): return {"error": "There is no file " + file}
	var r := Reader.new()
	if not r.load_file(file): return {"error": r.error}
	if DirAccess.make_dir_recursive_absolute(out) != OK: return {"error": "The folder %s can not be made." % out}
	var builder := Builder.new()
	var made := {}          # same pieces, size and color -> its file
	var list := []
	for i in r.cls.size():
		if r.cls[i] not in ["UnionOperation", "IntersectOperation"]: continue
		var at: Transform3D = r.prop(i, "CFrame", Transform3D())
		var turn := at.basis.get_rotation_quaternion()
		var one := {"path": _path(r, i), "class": r.cls[i], "position": [at.origin.x, at.origin.y, at.origin.z], "rotation": [turn.x, turn.y, turn.z, turn.w]}
		list.append(one)
		var pieces := Builder.pieces_of(r, i)
		var finished := Shapes.from_union(Builder.finished_of(r, i))
		if pieces.is_empty() and finished == null:
			var id := _asset_id(r, i)
			var stored := assets.path_join(id + ".rbxm")
			if id == "": one.error = "it has no pieces and no finished shape"; continue
			if assets == "" or not FileAccess.file_exists(stored): one.error = "its pieces are stored on Roblox as asset " + id; continue
			var q := Builder.open_bytes(FileAccess.get_file_as_bytes(stored))
			if q == null: one.error = "asset %s can not be read" % id; continue
			for k in q.cls.size():
				if pieces.is_empty(): pieces = Builder.pieces_of(q, k)
				if finished == null: finished = Shapes.from_union(Builder.finished_of(q, k))
		var size := Builder._size(r, i)
		var first: Vector3 = r.prop(i, "InitialSize", size)
		if first.x < 1e-6 or first.y < 1e-6 or first.z < 1e-6: first = size
		var color = Builder._color(r, i) if r.prop(i, "UsePartColor", 0) else null
		var same := Builder.signature(pieces, r.cls[i]) if not pieces.is_empty() else ""
		if same != "": same += str([size, first, color])
		if made.has(same): one.merge(made[same]); continue
		var got := {"error": "it has no pieces"}
		if not pieces.is_empty(): got = await builder.build(host, pieces, r.cls[i], first, finished, color, size / first)
		if got.has("error") and finished:
			var why: String = got.error
			got = Builder.from_finished(finished, color, size / first)
			got.check = "Roblox's finished shape, because " + why
		if got.has("error"): one.error = got.error; continue
		var name := "%04d_%s.glb" % [list.size(), r.text(i, "Name").validate_filename().left(60)]
		if not _save(got.mesh, out.path_join(name)): one.error = "the file %s can not be saved" % name; continue
		var result := {"file": name, "check": got.check, "triangles": got.tris}
		one.merge(result)
		if same != "": made[same] = result
	var f := FileAccess.open(out.path_join("unions.json"), FileAccess.WRITE)
	if f == null: return {"error": "unions.json can not be saved in " + out}
	f.store_string(JSON.stringify(list, "  "))
	return {"unions": list}

static func _path(r: Reader, i: int) -> String:
	var o := r.text(i, "Name")
	while r.parent[i] >= 0:
		i = r.parent[i]
		o = r.text(i, "Name") + "." + o
	return o

static func _asset_id(r: Reader, i: int) -> String:
	var hit := RegEx.create_from_string("\\d+").search(r.text(i, "AssetId"))
	return hit.get_string() if hit else ""

static func _save(mesh: ArrayMesh, path: String) -> bool:
	var n := MeshInstance3D.new()
	n.name = "Union"
	n.mesh = mesh
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var ok := doc.append_from_scene(n, state) == OK and doc.write_to_filesystem(state, path) == OK
	n.free()
	return ok
