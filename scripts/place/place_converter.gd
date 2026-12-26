@tool
extends RefCounted
## Turns a whole Roblox file (.rbxl, .rbxlx, .rbxm, .rbxmx) into a Godot project of its own.
## Every instance becomes a node with the same name and place in the tree. 1 stud = 1 Godot unit, so all numbers stay the same.
## What can not be converted is never made up: it is counted in roblox_report.txt.

signal progress(text: String)

const Reader := preload("res://scripts/unions/rbx_reader.gd")
const Shapes := preload("res://scripts/unions/rbx_shapes.gd")
const Builder := preload("res://scripts/unions/union_builder.gd")
const MeshFile := preload("res://scripts/unions/rbx_mesh_file.gd")
const Gui := preload("res://scripts/place/gui_builder.gd")
const RUNTIME := ["roblox_map.gd", "roblox_player.gd", "roblox_info.gd"]
const MARK := "roblox_report.txt"
const PARTS := ["Part", "MeshPart", "UnionOperation", "IntersectOperation", "WedgePart", "CornerWedgePart", "TrussPart", "Seat", "VehicleSeat",
	"SpawnLocation", "SkateboardPlatform", "FlagStand", "Platform"]
const LIGHTS := ["PointLight", "SpotLight", "SurfaceLight"]
const SCRIPTS := {"Script": ".server.luau", "LocalScript": ".client.luau", "ModuleScript": ".luau"}
const JOINTS := ["Weld", "WeldConstraint", "ManualWeld", "Snap", "Motor6D", "Motor", "Glue", "RigidConstraint"]
const SERVICES := ["Workspace", "Players", "Lighting", "ReplicatedFirst", "ReplicatedStorage", "ServerScriptService", "ServerStorage", "StarterGui", "StarterPack",
	"StarterPlayer", "Teams", "SoundService", "Chat", "TextChatService", "MaterialService", "LocalizationService", "TestService"]
const SIDES := [Vector3.RIGHT, Vector3.UP, Vector3.BACK, Vector3.LEFT, Vector3.DOWN, Vector3.FORWARD]          # NormalId
const BIG := 4096          # data blocks bigger than this are not copied to the nodes
## What is not drawn or does not run yet. The instance and its properties are always kept.
const NOT_YET := {
	"Script": "Scripts are saved as files, but do not run in Godot yet", "LocalScript": "Scripts are saved as files, but do not run in Godot yet", "ModuleScript": "Scripts are saved as files, but do not run in Godot yet",
	"Sound": "Sounds are not played", "ParticleEmitter": "Effects are not drawn", "Fire": "Effects are not drawn", "Smoke": "Effects are not drawn", "Sparkles": "Effects are not drawn",
	"Beam": "Effects are not drawn", "Trail": "Effects are not drawn", "SurfaceGui": "Text and pictures on parts (SurfaceGui, BillboardGui) are not drawn", "BillboardGui": "Text and pictures on parts (SurfaceGui, BillboardGui) are not drawn",
	"Animation": "Animations are not played", "KeyframeSequence": "Animations are not played", "Humanoid": "Characters stand still", "Sky": "The sky is Godot's",
	"HingeConstraint": "Moving joints do nothing", "SpringConstraint": "Moving joints do nothing", "RopeConstraint": "Moving joints do nothing", "RodConstraint": "Moving joints do nothing", "PrismaticConstraint": "Moving joints do nothing",
	"CylindricalConstraint": "Moving joints do nothing", "BallSocketConstraint": "Moving joints do nothing", "SurfaceAppearance": "Mesh pictures (TextureID, SurfaceAppearance) are not drawn"}

var r: Reader
var error := ""
var made := {}             # what was converted -> how many
var missing := {}          # what was not -> how many
var assets := ""
var _out := ""
var _host: Node
var _parts := PackedInt32Array()          # things with a place in the world, inside and including each instance
var _shape := {}           # instance -> [mesh, its own size, exact]
var _loose := {}           # parts that fall
var _hanging := {}         # not anchored, but welded: these stay where they are
var _wanted := {}          # instances that another one points at
var _common := {}          # type number -> {property -> value that most have}
var _mats := {}
var _pictures := {}
var _files := {}
var _unit := {}

## "" when it went well. out: a new or empty folder. Nothing is ever written over. assets_folder: see docs/PLACES.md
func run(host: Node, file: String, out: String, assets_folder := "") -> String:
	_host = host
	_out = out
	assets = assets_folder
	if Engine.get_version_info().hex < 0x040400: return "Converting needs Godot 4.4 or newer."
	if not FileAccess.file_exists(file): return "There is no file " + file
	if DirAccess.dir_exists_absolute(out) and (not DirAccess.get_files_at(out).is_empty() or not DirAccess.get_directories_at(out).is_empty()):
		return "The folder %s already has files in it. Pick a new one." % out
	await _say("Reading %s..." % file.get_file())
	r = Reader.new()
	r.everything = true
	if not r.load_file(file): return r.error
	if r.cls.is_empty(): return "There is nothing in this file."
	if DirAccess.make_dir_recursive_absolute(out) != OK: return "The folder %s can not be made." % out
	for d in ["place", "meshes", "scripts", "runtime"]: DirAccess.make_dir_recursive_absolute(out.path_join(d))
	_write(MARK, "This conversion was not finished.\n")
	_prepare()
	_scripts()
	await _shapes()
	var whole: bool = r.cls.has("Workspace")
	var tops := range(r.cls.size()).filter(func(i): return r.parent[i] == -1)
	var scenes := []
	if whole:
		for i in tops:
			if r.cls[i] not in SERVICES or r.cls[i] in scenes: continue
			await _say("Building %s..." % r.cls[i])
			if not _scene([i], r.cls[i]): return error
			scenes.append(r.cls[i])
		var rest := tops.filter(func(i): return r.cls[i] not in SERVICES)
		if not rest.is_empty() and not _scene(rest, "Other"): return error
	else:
		await _say("Building the model...")
		if not _scene(tops, "Model"): return error
		scenes.append("Model")
	for f in RUNTIME: _write("runtime/" + f, FileAccess.get_file_as_string("res://runtime/" + f))
	_main(whole, scenes)
	_project(file.get_file().get_basename())
	_write(MARK, report(file.get_file()))
	if error != "": return error
	await _say("Done.")
	return ""

func _say(t: String) -> void:
	progress.emit(t)
	await _host.get_tree().process_frame
	await _host.get_tree().process_frame

func _add(to: Dictionary, what: String, n := 1) -> void: to[what] = to.get(what, 0) + n

func _write(path: String, text: String) -> void:
	var f := FileAccess.open(_out.path_join(path), FileAccess.WRITE)
	if f == null: error = "%s can not be saved." % path
	else: f.store_string(text)

func _size(i: int) -> Vector3: return r.prop(i, "size", r.prop(i, "Size", Vector3.ONE))
func _at(i: int) -> Transform3D: return r.prop(i, "CFrame", Transform3D())
func _is_part(i: int) -> bool: return r.cls[i] in PARTS

# ---------------------------------------------------------------- before building

func _prepare() -> void:
	_parts.resize(r.cls.size())
	for i in r.cls.size():
		if NOT_YET.has(r.cls[i]): _add(missing, NOT_YET[r.cls[i]])
		if not (_is_part(i) or r.cls[i] in LIGHTS or r.cls[i] in ["Attachment", "Bone", "Decal", "Texture"]): continue
		var p := i
		while p >= 0: _parts[p] += 1; p = r.parent[p]
	# welded parts belong together
	var near := {}
	for i in r.cls.size():
		if r.cls[i] not in JOINTS: continue
		var a: int = r.prop(i, "Part0Internal", r.prop(i, "Part0", -1))
		var b: int = r.prop(i, "Part1Internal", r.prop(i, "Part1", -1))
		if a >= 0 and b >= 0: near[a] = true; near[b] = true
	for i in r.cls.size():
		if not _is_part(i) or r.prop(i, "Anchored", 0): continue
		if near.has(i) or not r.prop(i, "CanCollide", 1): _hanging[i] = true
		elif r.cls.has("Workspace"): _loose[i] = true          # a model has no ground to fall on
	if not _hanging.is_empty(): _add(missing, "Parts that are not anchored, but welded or without collision, stay where they are", _hanging.size())
	# what most instances of a class have is written once, not on every node
	for k in r.columns:
		var usual := {}
		for n in r.columns[k]:
			var seen := {}
			var most = null
			for v in r.columns[k][n]:
				if v is PackedByteArray and v.size() > 64: continue
				seen[v] = seen.get(v, 0) + 1
				if most == null or seen[v] > seen[most]: most = v
				if seen.size() > 500: break
			if most != null and seen[most] > 1: usual[n] = most
		_common[k] = usual
		for n in r.columns[k]:
			if r.columns[k][n] is Array and n in ["Value", "PrimaryPart", "Part0", "Part1", "Part0Internal", "Part1Internal", "Attachment0", "Attachment1", "Adornee", "CurrentCamera"] or n.ends_with("Ref"):
				for v in r.columns[k][n]: if v is int and v >= 0: _wanted[v] = true
	for n in r.skipped: _add(missing, "Properties of a type that is not known yet: " + n)
	for i in r.cls.size():
		if r.cls[i] == "Terrain":
			for n in ["SmoothGrid", "SmoothVoxelsUpgraded"]:
				var v = r.prop(i, n)
				if v is PackedByteArray and v.size() > 64: _add(missing, "Terrain (the painted land) is not converted")

func _scripts() -> void:
	FileAccess.open(_out.path_join("scripts/.gdignore"), FileAccess.WRITE).close()
	var used := {}
	for i in r.cls.size():
		if not SCRIPTS.has(r.cls[i]): continue
		var way := PackedStringArray()
		var p := r.parent[i]
		while p >= 0: way.insert(0, _clean(r.text(p, "Name") if r.parent[p] >= 0 else r.cls[p]).left(40)); p = r.parent[p]
		var dir := "scripts/" + "/".join(way.slice(0, 6))
		DirAccess.make_dir_recursive_absolute(_out.path_join(dir))
		var base := dir.path_join(_clean(r.text(i, "Name")))
		var file: String = base + SCRIPTS[r.cls[i]]
		var n := 1
		while used.has(file.to_lower()): n += 1; file = "%s (%d)%s" % [base, n, SCRIPTS[r.cls[i]]]
		used[file.to_lower()] = true
		var f := FileAccess.open(_out.path_join(file), FileAccess.WRITE)
		if f == null: error = file + " can not be saved."; continue
		var source = r.prop(i, "Source")
		if source is PackedByteArray: f.store_buffer(source)
		_files[i] = "res://" + file
		_add(made, "script files")

# ---------------------------------------------------------------- shapes

func _shapes() -> void:
	for n in ["box", "ball", "cylinder", "wedge", "corner_wedge"]: _unit[n] = _keep_mesh(_unit_shape(n), n)
	var solver := Builder.new()
	var done := {}
	var count := 0
	var all := range(r.cls.size()).filter(func(i): return r.cls[i] in ["UnionOperation", "IntersectOperation", "MeshPart", "SpecialMesh"])
	for i in all:
		count += 1
		if count % 200 == 1: await _say("Shapes: %d of %d..." % [count, all.size()])
		var c := r.cls[i]
		if c == "SpecialMesh" and int(r.prop(i, "MeshType", 5)) != 5: continue
		var size := _size(i) if c != "SpecialMesh" else Vector3.ONE
		var native: Vector3 = r.prop(i, "InitialSize", size)
		if native.x < 1e-6 or native.y < 1e-6 or native.z < 1e-6: native = size
		var id := _id(i, ["MeshContent", "MeshId", "MeshID"]) if not c.ends_with("Operation") else ""
		var key := [id, native] if id != "" else [c, native, _hash(i)]
		if done.has(key):
			_shape[i] = done[key]
			_count_shape(c, done[key][2])
			continue
		var mesh: Mesh = null
		var state := "exact"
		if c.ends_with("Operation"):
			var got := await solver.solve(_host, r, i, assets, native)
			if not got.has("error"): mesh = got.mesh
		elif id != "" and assets != "" and FileAccess.file_exists(assets.path_join(id + ".mesh")):
			mesh = MeshFile.read(FileAccess.get_file_as_bytes(assets.path_join(id + ".mesh")))
			if mesh and c == "MeshPart": native = mesh.get_aabb().size.max(Vector3.ONE * 1e-5)
		if mesh == null and c != "SpecialMesh":
			state = "rough"
			mesh = Shapes.from_physics(Builder.bytes(r, i, ["PhysicalConfigData"]))
		if mesh == null: state = "block"
		done[key] = [_keep_mesh(mesh, "%s_%05d" % [c.to_lower(), done.size()]) if mesh else null, native, state]
		_shape[i] = done[key]
		_count_shape(c, state)

func _count_shape(c: String, state: String) -> void:
	var what := "unions" if c.ends_with("Operation") else "meshes"
	match state:
		"exact": _add(made, what + " with their exact shape")
		"rough": _add(missing, "The exact shape of these %s is only on Roblox, so they have the rough one from the file" % what)
		_: _add(missing, "The shape of these %s is only on Roblox, so they are blocks" % what)

func _hash(i: int) -> String:
	var c := HashingContext.new()
	c.start(HashingContext.HASH_MD5)
	for n in ["AssetId", "ChildData", "ChildData2", "MeshData", "MeshData2", "PhysicalConfigData"]:
		var v = r.prop(i, n)
		if v is PackedByteArray and not v.is_empty(): c.update(v)
	return c.finish().hex_encode()

## Saves a mesh in the new project. Scenes then point at that file.
func _keep_mesh(m: Mesh, name: String) -> Mesh:
	var file := "meshes/%s.res" % name
	if m.resource_path != "": m = m.duplicate()
	if ResourceSaver.save(m, _out.path_join(file), ResourceSaver.FLAG_COMPRESS) != OK: error = file + " can not be saved."
	m.take_over_path("res://" + file)
	return m

static func _unit_shape(n: String) -> Mesh:
	match n:
		"ball":
			var m := SphereMesh.new()
			m.radius = .5; m.height = 1.0; m.radial_segments = 28; m.rings = 14
			return m
		"cylinder":
			var m := CylinderMesh.new()
			m.top_radius = .5; m.bottom_radius = .5; m.height = 1.0; m.radial_segments = 28; m.rings = 0
			return m
		"wedge": return Shapes.wedge()
		"corner_wedge": return Shapes.corner_wedge()
	return BoxMesh.new()

func _id(i: int, names: Array) -> String:
	for n in names:
		var id := Builder.number(r.text(i, n))
		if id != "": return id
	return ""

# ---------------------------------------------------------------- the tree

func _scene(items: Array, name: String) -> bool:
	var root: Node
	if name not in ["Model", "Other"]:
		root = _node(items[0], null, Transform3D())
		if name == "Workspace": root.set_script(load("res://runtime/roblox_map.gd"))
	else:
		root = Node3D.new()
		if name == "Model": root.set_script(load("res://runtime/roblox_map.gd"))
		var names := {}
		for i in items: _put(_node(i, root, Transform3D()), root, i, names)
	root.name = name
	var usual := {}
	for i in r.cls.size(): if not usual.has(r.cls[i]): usual[r.cls[i]] = _keepable(_common[r.kind[i]])
	if name in ["Workspace", "Model"]: root.set_meta("roblox_usual", usual)
	_own(root, root)
	var pack := PackedScene.new()
	var ok := pack.pack(root) == OK and ResourceSaver.save(pack, _out.path_join("place/%s.scn" % name), ResourceSaver.FLAG_COMPRESS) == OK
	root.free()
	if not ok: error = "place/%s.scn can not be saved." % name
	return ok

func _put(n: Node, into: Node, i: int, names: Dictionary) -> void:
	var title := r.text(i, "Name")
	var base := title.validate_node_name().strip_edges()
	if base == "": base = r.cls[i]
	var pick := base
	var k: int = names.get(base, 0)
	while names.has(pick): k += 1; pick = "%s_%d" % [base, k + 1]
	names[base] = k
	names[pick] = names.get(pick, 0)
	n.name = pick
	if pick != title: n.set_meta("roblox_name", title)
	into.add_child(n)

static func _own(n: Node, root: Node) -> void:
	for c in n.get_children(): c.owner = root; _own(c, root)

## at: where the parent is in the world.
func _node(i: int, into: Node, at: Transform3D) -> Node:
	var c := r.cls[i]
	var here := Transform3D()
	var n: Node
	if _is_part(i):
		here = _at(i)
		n = _part(i, _solid(here), at if into is Node3D else Transform3D())
	elif c in ["Attachment", "Bone"]:
		n = Marker3D.new()
		n.transform = _at(i)
		here = at * n.transform
	elif c in LIGHTS and r.parent[i] >= 0: n = _light(i); here = at
	elif c in ["Decal", "Texture"]: n = _picture(i); here = at
	elif c == "ScreenGui": n = Gui.screen(self, i)
	elif c == "Workspace" or c != "StarterGui" and _parts[i] > 0:
		n = Node3D.new()
		if into is Node3D and at != Transform3D(): n.transform = at.affine_inverse()          # so everything inside is in world numbers
	else:
		n = Node.new()
		if c in Gui.BOXES: _add(missing, "Interface pieces that are not in a ScreenGui (on parts, or stored for scripts) are not drawn")
	_remember(i, n)
	if c == "ScreenGui": return n          # it made its own children
	var names := {}
	for q in r.children[i]:
		var k := _node(q, n, _solid(here))
		_put(k, n, q, names)
	return n

## A turn can never be broken in Godot: some files have unusable numbers in them.
static func _solid(t: Transform3D) -> Transform3D:
	if not t.is_finite(): return Transform3D()
	return Transform3D(t.basis.orthonormalized() if absf(t.basis.determinant()) > 1e-6 else Basis(), t.origin)

func _remember(i: int, n: Node) -> void:
	n.set_meta("roblox_class", r.cls[i])
	if _wanted.has(i): n.set_meta("roblox_id", i)
	var own := {}
	var usual: Dictionary = _common[r.kind[i]]
	for p in r.columns[r.kind[i]]:
		var v = r.prop(i, p)
		if v == null or p in ["Name", "Source", "Tags"] or usual.has(p) and typeof(usual[p]) == typeof(v) and usual[p] == v: continue
		own[p] = v
	own = _keepable(own)
	if not own.is_empty(): n.set_meta("roblox", own)
	if _files.has(i): n.set_meta("roblox_script", _files[i])
	for t in _tags(i): n.add_to_group("tag:" + t, true)
	_add(made, "instances")

func _tags(i: int) -> PackedStringArray:
	var o := PackedStringArray()
	var v = r.prop(i, "Tags")
	if not v is PackedByteArray: return o
	var from := 0
	for k in v.size() + 1:
		if k < v.size() and v[k] != 0: continue
		if k > from: o.append(v.slice(from, k).get_string_from_utf8())
		from = k + 1
	return o

static func _keepable(all: Dictionary) -> Dictionary:
	var o := {}
	for p in all:
		var v = all[p]
		if v is PackedByteArray:
			if v.size() > BIG or v.is_empty() and p.ends_with("Data"): continue
			var text: String = "" if v.has(0) else v.get_string_from_utf8()
			if text.to_utf8_buffer() == v: v = text
		o[p] = v
	return o

# ---------------------------------------------------------------- things you can see

func _part(i: int, at: Transform3D, over: Transform3D) -> Node3D:
	var size := _size(i)
	var c := r.cls[i]
	var look := _look(i, size)          # [mesh, turn and size, exact colors]
	var shape := _collision(i, size)
	var clear := clampf(r.prop(i, "Transparency", 0.0), 0, 1)
	var m := MeshInstance3D.new()
	m.mesh = look[0]
	m.transform = look[1]
	m.visible = clear < .995 and look[1].basis.determinant() != 0
	_paint(i, m, look[2], clear)
	if not r.prop(i, "CastShadow", 1): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var n: Node3D = m
	var local := over.affine_inverse() * at
	if _loose.has(i):
		var b := RigidBody3D.new()
		b.mass = maxf(size.x * size.y * size.z * .7, .01)
		var s := CollisionShape3D.new()
		s.shape = _body_shape(shape)
		if shape[0] == "cylinder": s.rotation.z = PI / 2
		b.add_child(s)
		s.name = "Collision"
		b.add_child(m)
		m.name = "Mesh"
		n = b
		n.transform = local
		_add(made, "loose parts that fall")
	else:
		if _parts[i] > 1 or look[3]:          # its children must not be stretched with it
			n = Node3D.new()
			n.add_child(m)
			m.name = "Mesh"
			n.transform = local
		else: n.transform = local * look[1]
		if r.prop(i, "CanCollide", 1): n.set_meta("solid", shape); n.set_meta("solid_at", Transform3D() if n != m else look[1].affine_inverse())
	if c == "SpawnLocation" and r.prop(i, "Enabled", 1): n.add_to_group("roblox_spawn", true); n.set_meta("top", size.y / 2)
	_add(made, "parts")
	return n

func _look(i: int, size: Vector3) -> Array:
	var mesh: Mesh = _unit.box
	var fit := Transform3D(Basis.from_scale(size), Vector3.ZERO)
	var own := false
	var c := r.cls[i]
	var kind := _kind(i)
	if _shape.has(i) and _shape[i][0]:
		mesh = _shape[i][0]
		fit.basis = Basis.from_scale(size / _shape[i][1])
		own = c.ends_with("Operation") and not r.prop(i, "UsePartColor", 0) and _shape[i][2] == "exact"
	elif kind != "box":
		mesh = _unit[kind]
		if kind == "ball": fit.basis = Basis.from_scale(Vector3.ONE * minf(size.x, minf(size.y, size.z)))
		if kind == "cylinder": fit.basis = _lying(size)
	var moved := false
	for q in r.children[i]:
		if r.cls[q] not in ["SpecialMesh", "BlockMesh", "CylinderMesh"]: continue
		var by: Vector3 = r.prop(q, "Scale", Vector3.ONE)
		var full := size * by
		fit = Transform3D(Basis.from_scale(full), r.prop(q, "Offset", Vector3.ZERO))
		own = false
		moved = fit.origin != Vector3.ZERO
		mesh = _unit.box
		if r.cls[q] == "CylinderMesh": mesh = _unit.cylinder
		elif r.cls[q] == "SpecialMesh":
			match int(r.prop(q, "MeshType", 5)):
				0:          # Head
					mesh = _unit.cylinder
					var w := minf(size.x, size.z) * 1.25
					fit.basis = Basis.from_scale(Vector3(w * by.x, full.y, w * by.z))
				2: mesh = _unit.wedge
				3: mesh = _unit.ball
				4: mesh = _unit.cylinder; fit.basis = _lying(full)
				5:
					if _shape.has(q) and _shape[q][0]: mesh = _shape[q][0]; fit.basis = Basis.from_scale(by)
					else: fit.basis = Basis.from_scale(size)
	return [mesh, fit, own, moved]

static func _lying(size: Vector3) -> Basis:          # Roblox cylinders lie along X
	var w := minf(size.y, size.z)
	return Basis(Vector3.BACK, PI / 2) * Basis.from_scale(Vector3(w, size.x, w))

func _kind(i: int) -> String:
	match r.cls[i]:
		"WedgePart": return "wedge"
		"CornerWedgePart": return "corner_wedge"
		"Part", "SpawnLocation", "Seat": return ["ball", "box", "cylinder", "wedge", "corner_wedge"][clampi(int(r.prop(i, "shape", r.prop(i, "Shape", 1))), 0, 4)]
	return "box"

## What you bump into: ["box", size], ["ball", radius], ["cylinder", radius, length], or ["hull" / "faces", mesh, scale].
func _collision(i: int, size: Vector3) -> Array:
	var way := int(r.prop(i, "CollisionFidelity", 0))
	if _shape.has(i) and _shape[i][0] and way != 2: return ["hull" if way == 1 or _loose.has(i) else "faces", _shape[i][0], size / _shape[i][1]]
	match _kind(i):
		"ball": return ["ball", minf(size.x, minf(size.y, size.z)) / 2]
		"cylinder": return ["cylinder", minf(size.y, size.z) / 2, size.x]
		"wedge": return ["hull", _unit.wedge, size]
		"corner_wedge": return ["hull", _unit.corner_wedge, size]
	return ["box", size]

static func _body_shape(s: Array) -> Shape3D: return load("res://runtime/roblox_map.gd").shape_of(s)

func _paint(i: int, m: MeshInstance3D, own: bool, clear: float) -> void:
	var kind := int(r.prop(i, "Material", 256))
	if own: for s in m.mesh.get_surface_count(): m.set_surface_override_material(s, _material((m.mesh.surface_get_material(s) as StandardMaterial3D).albedo_color, clear, kind))
	else: m.material_override = _material(r.prop(i, "Color3uint8", Color8(163, 162, 165)), clear, kind)

func _material(color: Color, clear: float, kind: int) -> StandardMaterial3D:
	clear = snappedf(clear, .01)
	var key := [color.to_html(false), clear, kind]
	if _mats.has(key): return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color, 1 - clear)
	m.roughness = .85
	if clear > 0: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	match kind:
		256, 272: m.roughness = .5 if kind == 272 else .7          # Plastic, SmoothPlastic
		288: m.emission_enabled = true; m.emission = color; m.emission_energy_multiplier = 1.5          # Neon
		1040, 1056, 1072, 1088: m.metallic = .5; m.roughness = .45          # CorrodedMetal, DiamondPlate, Foil, Metal
		1536, 1568: m.roughness = .1          # Ice, Glass
	if kind not in [256, 272, 288]: _add(missing, "Materials (wood, brick, ...) have their color, but not Roblox's own texture")
	_mats[key] = m
	return m

func _light(i: int) -> Light3D:
	var l: Light3D
	var far := maxf(r.prop(i, "Range", 8.0), .1)
	if r.cls[i] == "PointLight":
		l = OmniLight3D.new()
		l.omni_range = far
	else:
		l = SpotLight3D.new()
		l.spot_range = far
		l.spot_angle = clampf(r.prop(i, "Angle", 90.0) / 2, 1, 89)
		var way: Vector3 = SIDES[int(r.prop(i, "Face", 5)) % 6]
		var on := _size(r.parent[i]) if _is_part(r.parent[i]) else Vector3.ZERO
		l.transform = Transform3D(Basis.looking_at(way, Vector3.RIGHT if absf(way.y) > .5 else Vector3.UP), way * on / 2)
	l.light_color = r.prop(i, "Color", Color.WHITE)
	l.light_energy = r.prop(i, "Brightness", 1.0)
	l.shadow_enabled = bool(r.prop(i, "Shadows", 0))
	l.visible = bool(r.prop(i, "Enabled", 1))
	_add(made, "lights")
	return l

func picture(id: String) -> Texture2D:
	if _pictures.has(id): return _pictures[id]
	_pictures[id] = null
	if id != "" and assets != "":
		for e in ["png", "jpg", "webp"]:
			var f := assets.path_join(id + "." + e)
			var image := Image.load_from_file(f) if FileAccess.file_exists(f) else null
			if image == null: continue
			image.generate_mipmaps()
			var t := ImageTexture.create_from_image(image)
			var file := "meshes/picture_%s.res" % id
			if ResourceSaver.save(t, _out.path_join(file), ResourceSaver.FLAG_COMPRESS) == OK: t.take_over_path("res://" + file)
			_pictures[id] = t
			break
	return _pictures[id]

func _picture(i: int) -> Node:
	var m := MeshInstance3D.new()
	var id := _id(i, ["TextureContent", "TextureId", "TextureID", "Texture"])
	var t := picture(id)
	if t == null or r.parent[i] < 0 or not _is_part(r.parent[i]):
		if id != "": _add(missing, "Decals and textures without their picture stay blank")
		m.visible = false
		return m
	var size := _size(r.parent[i])
	var out: Vector3 = SIDES[int(r.prop(i, "Face", 5)) % 6]
	var up := Vector3.FORWARD if absf(out.y) > .5 else Vector3.UP
	var right := up.cross(out)
	var q := QuadMesh.new()
	q.size = Vector2(absf(right.dot(size)), absf(up.dot(size)))
	m.mesh = q
	m.transform = Transform3D(Basis(right, up, out), out * (absf(out.dot(size)) / 2 + .01))
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = t
	paint.albedo_color = Color(r.prop(i, "Color3", Color.WHITE), 1 - clampf(r.prop(i, "Transparency", 0.0), 0, 1))
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if r.cls[i] == "Texture":
		var u := maxf(r.prop(i, "StudsPerTileU", 2.0), .01)
		var v := maxf(r.prop(i, "StudsPerTileV", 2.0), .01)
		paint.uv1_scale = Vector3(q.size.x / u, q.size.y / v, 1)
		paint.uv1_offset = Vector3(r.prop(i, "OffsetStudsU", 0.0) / u, r.prop(i, "OffsetStudsV", 0.0) / v, 0)
	m.material_override = paint
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add(made, "decals and textures")
	return m

# ---------------------------------------------------------------- the project around it

func _first(cls: String) -> int: return r.cls.find(cls)

func _of(cls: String, name: String, fallback):
	var i := _first(cls)
	return r.prop(i, name, fallback) if i >= 0 else fallback

static func _col(c: Color) -> String: return "Color(%f, %f, %f, 1)" % [c.r, c.g, c.b]

func _main(whole: bool, scenes: Array) -> void:
	var time := _first("Lighting")
	var clock := 14.0
	if time >= 0:
		var t := r.text(time, "TimeOfDay").split(":")
		if t.size() > 1: clock = t[0].to_float() + t[1].to_float() / 60
	var a := clock / 24 * TAU
	var lean := deg_to_rad(_of("Lighting", "GeographicLatitude", 0.0))
	var sun := Vector3(sin(a), -cos(a), 0).rotated(Vector3.RIGHT, lean)
	var night := sun.y < 0
	var b := Basis.looking_at(sun if night else -sun, Vector3.BACK)
	var o := PackedStringArray(["[gd_scene format=3]", ""])
	var shown := scenes.filter(func(s): return s in ["Workspace", "Model", "StarterGui"])
	for s in shown: o.append('[ext_resource type="PackedScene" path="res://place/%s.scn" id="%s"]' % [s, s])
	o.append('[ext_resource type="Script" path="res://runtime/roblox_player.gd" id="player"]\n')
	o.append('[sub_resource type="ProceduralSkyMaterial" id="s1"]\n')
	o.append('[sub_resource type="Sky" id="s2"]\nsky_material = SubResource("s1")\n')
	o.append('[sub_resource type="Environment" id="e"]\nbackground_mode = 2\nbackground_energy_multiplier = %s\nsky = SubResource("s2")\nambient_light_source = 2\nambient_light_color = %s\nambient_light_energy = 1.0' % ["0.05" if night else "1.0", _col(_of("Lighting", "OutdoorAmbient", Color8(127, 127, 127)))])
	var fog: float = _of("Lighting", "FogEnd", 100000.0)
	if fog < 10000: o.append('fog_enabled = true\nfog_mode = 1\nfog_light_color = %s\nfog_density = 1.0\nfog_depth_begin = %f\nfog_depth_end = %f' % [_col(_of("Lighting", "FogColor", Color.GRAY)), _of("Lighting", "FogStart", 0.0), maxf(fog, 1)])
	o.append('\n[node name="Main" type="Node3D"]\n')
	o.append('[node name="Sky" type="WorldEnvironment" parent="."]\nenvironment = SubResource("e")\n')
	o.append('[node name="Sun" type="DirectionalLight3D" parent="."]\ntransform = Transform3D(%f, %f, %f, %f, %f, %f, %f, %f, %f, 0, 0, 0)\nlight_energy = %f\nshadow_enabled = %s\ndirectional_shadow_max_distance = 300.0\n' % [b.x.x, b.y.x, b.z.x, b.x.y, b.y.y, b.z.y, b.x.z, b.y.z, b.z.z,
		clampf(_of("Lighting", "Brightness", 2.0) * .3, 0, 3) * (.1 if night else 1.0), "true" if _of("Lighting", "GlobalShadows", 1) else "false"])
	for s in shown: o.append('[node name="%s" parent="." instance=ExtResource("%s")]\n' % [s, s])
	var jump: float = _of("StarterPlayer", "CharacterJumpPower", 50.0)
	if not _of("StarterPlayer", "CharacterUseJumpPower", 1): jump = sqrt(2 * _of("Workspace", "Gravity", 196.2) * _of("StarterPlayer", "CharacterJumpHeight", 7.2))
	o.append('[node name="Player" type="CharacterBody3D" parent="."]\nscript = ExtResource("player")\nwalk_speed = %f\njump_power = %f\nlowest = %f\nflying = %s\n' % [_of("StarterPlayer", "CharacterWalkSpeed", 16.0), jump, _of("Workspace", "FallenPartsDestroyHeight", -500.0), "false" if whole else "true"])
	_write("main.tscn", "\n".join(o))

func _project(name: String) -> void:
	_write("project.godot", '; Made by VibeCoded RBX to Godot\nconfig_version=5\n\n[application]\n\nconfig/name=%s\nrun/main_scene="res://main.tscn"\n\n[physics]\n\n3d/physics_engine="Jolt Physics"\n3d/default_gravity=%f\njolt_physics_3d/limits/max_bodies=65536\n\n[rendering]\n\nlights_and_shadows/directional_shadow/size=4096\n' % [JSON.stringify(name), _of("Workspace", "Gravity", 196.2)])

func report(file: String) -> String:
	var o := PackedStringArray(["CONVERTED FROM " + file, "", "Open project.godot in Godot 4.4 or newer and press Play.",
		"WASD walk, Space jump, right mouse look, wheel zoom, F fly.", "", "DONE"])
	for k in made: o.append("  %d %s" % [made[k], k])
	o.append("\nNOT THE SAME AS IN ROBLOX YET")
	if missing.is_empty(): o.append("  Nothing found.")
	var keys := missing.keys()
	keys.sort_custom(func(a, b): return missing[a] > missing[b])
	for k in keys: o.append("  %d x  %s" % [missing[k], k])
	o.append("  The sun, the sky and the shine of materials are Godot's, set close to the place's own settings.")
	o.append("\nNothing is thrown away quietly: every instance is in the scenes in the folder place, and keeps its Roblox properties (runtime/roblox_info.gd reads them).")
	o.append("Only data blocks over %d bytes are left out, such as the raw data of unions and terrain." % BIG)
	return "\n".join(o) + "\n"

static func _clean(s: String) -> String:
	var o := ""
	for ch in s: o += ch if ch in " -_" or ch >= "0" and ch <= "9" or ch.to_lower() >= "a" and ch.to_lower() <= "z" else ""
	o = o.strip_edges().left(60).strip_edges()
	return o if o != "" else "Item"
