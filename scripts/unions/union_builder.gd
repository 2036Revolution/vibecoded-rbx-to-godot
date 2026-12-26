@tool
extends RefCounted
## Builds a union again from its own pieces and negatives, layer by layer, like Separate and Union in Roblox Studio.
## Godot's CSG nodes do the cutting. A negative only cuts its own layer (idea from rbxunionmesh2godot).

const Reader := preload("rbx_reader.gd")
const Shapes := preload("rbx_shapes.gd")
const ROUND := 28          # sides of a ball or cylinder. Roblox uses about as many
const GROUPS := ["UnionOperation", "IntersectOperation", "PartOperation", "NegateOperation"]
const PARTS := ["Part", "WedgePart", "CornerWedgePart", "TrussPart", "SpawnLocation", "Seat", "VehicleSeat", "SkateboardPlatform", "FlagStand", "Platform"]

var problem := ""
var sides := ROUND
var _paint := {}

# ---------------------------------------------------------------- reading

static func open_bytes(b: PackedByteArray) -> Reader:
	var r := Reader.new()
	return r if r.load_bytes(b) else null

static func bytes(r: Reader, i: int, names: Array) -> PackedByteArray:
	for n in names:
		var v = r.prop(i, n)
		if v is PackedByteArray and not v.is_empty(): return v
	return PackedByteArray()

static func pieces_of(r: Reader, i: int) -> PackedByteArray: return bytes(r, i, ["ChildData2", "ChildData"])
static func finished_of(r: Reader, i: int) -> PackedByteArray: return bytes(r, i, ["MeshData2", "MeshData"])

static func _tops(r: Reader) -> Array:
	var o := []
	for i in r.cls.size(): if r.parent[i] == -1 and (r.cls[i] in PARTS or r.cls[i] in GROUPS or r.cls[i] == "MeshPart"): o.append(i)
	return o

static func _size(r: Reader, i: int) -> Vector3: return r.prop(i, "size", r.prop(i, "Size", Vector3(4, 1.2, 2)))
static func _shape(r: Reader, i: int) -> int: return int(r.prop(i, "shape", r.prop(i, "Shape", 1)))
static func _color(r: Reader, i: int) -> Color: return r.prop(i, "Color3uint8", Color8(163, 162, 165))

## Two unions with the same answer are the same: same pieces, negatives, sizes, places and colors, in any order. Names do not count.
## "" when a piece can not be read. Then it is never treated as the same.
static func signature(kids: PackedByteArray, cls := "UnionOperation", depth := 0) -> String:
	var r := open_bytes(kids) if depth < 64 else null
	if r == null: return ""
	var all := []
	for i in _tops(r):
		var c: Transform3D = r.prop(i, "CFrame", Transform3D())
		var me := [r.cls[i], _nums(_size(r, i)), _nums(c.origin), _nums(c.basis.x), _nums(c.basis.y), _nums(c.basis.z)]
		if r.cls[i] in GROUPS:
			var inside := signature(pieces_of(r, i), r.cls[i], depth + 1)
			if inside == "": return ""
			me.append_array([_nums(r.prop(i, "InitialSize", Vector3.ZERO)), inside])
			if r.cls[i] != "NegateOperation": me.append(_color(r, i).to_html() if r.prop(i, "UsePartColor", 0) else "")
		elif r.cls[i] == "MeshPart": return ""
		else: me.append_array([_shape(r, i), _color(r, i).to_html()])
		all.append(str(me))
	if all.is_empty(): return ""
	all.sort()
	return (cls + "|".join(all)).md5_text()

static func _nums(v: Vector3) -> String: return "%.4f,%.4f,%.4f" % [snappedf(v.x, .0001) + 0.0, snappedf(v.y, .0001) + 0.0, snappedf(v.z, .0001) + 0.0]

# ---------------------------------------------------------------- the pieces as CSG nodes

## One layer: all pieces together, then every negative of this layer cuts. Deeper layers are done first.
func layer(kids: PackedByteArray, cls := "UnionOperation", color = null, depth := 0) -> CSGCombiner3D:
	var r := open_bytes(kids) if depth < 64 else null
	if r == null: problem = "the pieces can not be read"; return null
	var top := CSGCombiner3D.new()
	var plus := []
	var minus := []
	for i in _tops(r): (minus if r.cls[i] == "NegateOperation" else plus).append(i)
	if plus.is_empty(): problem = "a layer has only negatives in it"; top.free(); return null
	var first: Color = color if color != null else _color(r, plus[0])
	for i in plus + minus:
		var cut: bool = i in minus
		var n := _piece(r, i, first if cut else color, depth)
		if n == null: top.free(); return null
		n.name = ("Negative" if cut else "Piece")
		n.operation = CSGShape3D.OPERATION_SUBTRACTION if cut else CSGShape3D.OPERATION_INTERSECTION if cls == "IntersectOperation" and i != plus[0] else CSGShape3D.OPERATION_UNION
		top.add_child(n, true)
	return top

func _piece(r: Reader, i: int, color, depth: int) -> CSGShape3D:
	var size := _size(r, i)
	var at: Transform3D = r.prop(i, "CFrame", Transform3D())
	var n: CSGShape3D
	if r.cls[i] in GROUPS:
		if color == null and r.prop(i, "UsePartColor", 0): color = _color(r, i)
		var kids := pieces_of(r, i)
		if not kids.is_empty(): n = layer(kids, r.cls[i], color, depth + 1)
		else:
			var m := Shapes.from_union(finished_of(r, i))
			if m == null: problem = "a union inside it has no pieces and no shape"
			else:
				n = CSGMesh3D.new()
				n.mesh = _one_color(m, color if color != null else _color(r, i))
		if n == null: return null
		var made: Vector3 = r.prop(i, "InitialSize", Vector3.ZERO)
		if made.x > 1e-6 and made.y > 1e-6 and made.z > 1e-6: at.basis = at.basis * Basis.from_scale(size / made)
		n.transform = at
		return n
	if r.cls[i] == "MeshPart": problem = "there is a MeshPart inside it"; return null
	var c: Color = color if color != null else _color(r, i)
	var kind := _shape(r, i) if r.cls[i] in ["Part", "SpawnLocation", "Seat"] else 3 if r.cls[i] == "WedgePart" else 4 if r.cls[i] == "CornerWedgePart" else 1
	match kind:
		0:
			n = CSGSphere3D.new()
			n.radius = minf(size.x, minf(size.y, size.z)) / 2
			n.radial_segments = sides
			n.rings = sides / 2
		2:          # lies along X
			n = CSGCylinder3D.new()
			n.radius = minf(size.y, size.z) / 2
			n.height = size.x
			n.sides = sides
			at.basis = at.basis * Basis(Vector3.BACK, PI / 2)
		3, 4:
			n = CSGMesh3D.new()
			n.mesh = _one_color(Shapes.wedge() if kind == 3 else Shapes.corner_wedge(), c)
			at.basis = at.basis * Basis.from_scale(size)
		_:
			n = CSGBox3D.new()
			n.size = size
	n.set("material", _mat(c))
	n.transform = at
	return n

func _mat(c: Color) -> StandardMaterial3D:
	var k := c.to_html(false)
	if not _paint.has(k):
		_paint[k] = StandardMaterial3D.new()
		_paint[k].albedo_color = c
		_paint[k].resource_name = k
	return _paint[k]

func _one_color(m: ArrayMesh, c: Color) -> ArrayMesh:
	var a := m.surface_get_arrays(0)
	var b := []
	b.resize(Mesh.ARRAY_MAX)
	b[Mesh.ARRAY_VERTEX] = a[Mesh.ARRAY_VERTEX]
	b[Mesh.ARRAY_NORMAL] = a[Mesh.ARRAY_NORMAL]
	b[Mesh.ARRAY_INDEX] = a[Mesh.ARRAY_INDEX]
	var o := ArrayMesh.new()
	o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
	o.surface_set_material(0, _mat(c))
	return o

# ---------------------------------------------------------------- the finished shape

## {mesh, tris, check} or {error}. size = InitialSize. scale = Size / InitialSize. finished = the shape that Roblox saved, to compare with, or null.
func build(host: Node, kids: PackedByteArray, cls: String, size: Vector3, finished: ArrayMesh, color = null, scale := Vector3.ONE) -> Dictionary:
	var got := {}
	for n in [ROUND, 48, 96]:          # small bits cut out of a ball need a rounder one
		sides = n
		got = await _build(host, kids, cls, size, finished, color, scale)
		if not got.has("error") or problem != "": break
	return got

func _build(host: Node, kids: PackedByteArray, cls: String, size: Vector3, finished: ArrayMesh, color, scale: Vector3) -> Dictionary:
	problem = ""
	var top := layer(kids, cls, color)
	if top == null: return {"error": problem}
	top.position = Vector3(0, -50000, 0)          # nobody sees it being made
	host.add_child(top)
	for i in 3: await host.get_tree().process_frame
	var baked := top.get_meshes()
	var tri := _triangles(baked[1] if baked.size() > 1 else null)
	host.remove_child(top)
	top.free()
	if tri.v.is_empty(): return {"error": "nothing is left after cutting"}
	_drop_slivers(tri)
	var box := _box(tri.v)
	var off := (box.size - size).abs()
	var max_off := maxf(off.x, maxf(off.y, off.z))
	if size.length() > 0 and max_off > maxf(.05, .04 * maxf(size.x, maxf(size.y, size.z))):
		return {"error": "the size is off by %.2f" % max_off}
	var check := "size matches"
	if finished:
		var real := _triangles(finished)
		var a := volume(tri.v)
		var b := volume(real.v)
		var far := (_box(real.v).get_center() - box.get_center()).length()
		check = "volume is %.1f%% of Roblox's" % (100.0 * a / b)
		if absf(a / b - 1.0) > .07 or far > .05 * maxf(box.size.length(), .1): return {"error": check}
	return {"mesh": _finish(tri, scale), "tris": tri.v.size() / 3, "check": check}

## Finds the pieces of union i, in the file or in the asset folder, and builds it. {mesh, tris, check} or {error}.
func solve(host: Node, r: Reader, i: int, assets: String, native: Vector3, color = null, scale := Vector3.ONE) -> Dictionary:
	var pieces := pieces_of(r, i)
	var finished := Shapes.from_union(finished_of(r, i))
	if pieces.is_empty() and finished == null:
		var id := asset_id(r, i)
		if id == "": return {"error": "it has no pieces and no finished shape"}
		var stored := assets.path_join(id + ".rbxm")
		if assets == "" or not FileAccess.file_exists(stored): return {"error": "its pieces are stored on Roblox as asset " + id}
		var q := open_bytes(FileAccess.get_file_as_bytes(stored))
		if q == null: return {"error": "asset %s can not be read" % id}
		for k in q.cls.size():
			if pieces.is_empty(): pieces = pieces_of(q, k)
			if finished == null: finished = Shapes.from_union(finished_of(q, k))
	var same := signature(pieces, r.cls[i]) if not pieces.is_empty() else ""
	if same != "":
		same += str([native, color, scale])
		if _solved.has(same): return _solved[same]
	var got := {"error": "it has no pieces"}
	if not pieces.is_empty(): got = await build(host, pieces, r.cls[i], native, finished, color, scale)
	if got.has("error") and finished:
		var why: String = got.error
		got = from_finished(finished, color, scale)
		got.check = "Roblox's finished shape, because " + why
	if same != "" and not got.has("error"): _solved[same] = got
	return got

static func asset_id(r: Reader, i: int) -> String: return number(r.text(i, "AssetId") if r.text(i, "AssetId") != "" else r.text(i, "Content"))

## The number in rbxassetid://123 and http://www.roblox.com/asset/?id=123
static func number(link: String) -> String:
	var hit := RegEx.create_from_string("(?:id=|assetid://)(\\d+)").search(link)
	return hit.get_string(1) if hit else link if link.is_valid_int() else ""

var _solved := {}

## The shape Roblox saved, for unions whose pieces can not be used.
static func from_finished(finished: ArrayMesh, color = null, scale := Vector3.ONE) -> Dictionary:
	var t := _triangles(finished)
	if color != null: t.c.fill(color)
	return {"mesh": _finish(t, scale), "tris": t.v.size() / 3}

static func _triangles(m: ArrayMesh) -> Dictionary:
	var v := PackedVector3Array()
	var c := PackedColorArray()
	if m:
		for s in m.get_surface_count():
			var a := m.surface_get_arrays(s)
			var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var mat := m.surface_get_material(s) as StandardMaterial3D
			var col := mat.albedo_color if mat else Color.WHITE
			if a[Mesh.ARRAY_INDEX] != null and not a[Mesh.ARRAY_INDEX].is_empty(): for i in a[Mesh.ARRAY_INDEX]: v.append(p[i])
			else: v.append_array(p)
			var paint = a[Mesh.ARRAY_COLOR]
			if paint != null and not paint.is_empty():
				if a[Mesh.ARRAY_INDEX] != null and not a[Mesh.ARRAY_INDEX].is_empty(): for i in a[Mesh.ARRAY_INDEX]: c.append(paint[i])
				else: c.append_array(paint)
			while c.size() < v.size(): c.append(col)
	return {"v": v, "c": c}

static func _box(v: PackedVector3Array) -> AABB:
	var b := AABB(v[0], Vector3.ZERO)
	for p in v: b = b.expand(p)
	return b

static func volume(v: PackedVector3Array) -> float:
	var s := 0.0
	var o := v[0]
	for i in range(0, v.size(), 3): s += (v[i] - o).dot((v[i + 1] - o).cross(v[i + 2] - o))
	return absf(s) / 6

## Where a piece and a negative touch exactly, a hair-thin leaf can stay behind. Loose bits with no volume go away.
static func _drop_slivers(t: Dictionary) -> void:
	var v: PackedVector3Array = t.v
	var up := PackedInt32Array()
	var ids := {}
	var corner := PackedInt32Array()
	for p in v:
		var k := p.snappedf(.0001)
		if not ids.has(k): ids[k] = up.size(); up.append(up.size())
		corner.append(ids[k])
	var root := func(i: int) -> int:
		while up[i] != i: up[i] = up[up[i]]; i = up[i]
		return i
	for i in range(0, v.size(), 3):
		var a: int = root.call(corner[i])
		for q in [1, 2]:
			var b: int = root.call(corner[i + q])
			if a != b: up[b] = a
	var parts := {}
	for i in range(0, v.size(), 3): parts.get_or_add(root.call(corner[i]), []).append(i)
	if parts.size() < 2: return
	var vol := {}
	var most := 0.0
	for k in parts:
		var w := PackedVector3Array()
		for i in parts[k]: w.append_array([v[i], v[i + 1], v[i + 2]])
		vol[k] = volume(w)
		most = maxf(most, vol[k])
	var nv := PackedVector3Array()
	var nc := PackedColorArray()
	for k in parts:
		if vol[k] < most * 1e-4: continue
		for i in parts[k]: for q in 3: nv.append(v[i + q]); nc.append(t.c[i + q])
	t.v = nv
	t.c = nc

## Round areas are smooth, real edges stay sharp. One surface per color, so the colors also work outside Godot.
static func _finish(t: Dictionary, scale := Vector3.ONE) -> ArrayMesh:
	var v: PackedVector3Array = t.v
	if scale != Vector3.ONE: for i in v.size(): v[i] *= scale
	var flat := PackedVector3Array()
	var around := {}
	for i in range(0, v.size(), 3):
		flat.append((v[i + 2] - v[i]).cross(v[i + 1] - v[i]))
		for q in 3: around.get_or_add(v[i + q].snappedf(.0001), PackedInt32Array()).append(i / 3)
	var edge := cos(deg_to_rad(30))
	var by_color := {}
	for i in range(0, v.size(), 3): by_color.get_or_add(t.c[i], PackedInt32Array()).append(i)
	var m := ArrayMesh.new()
	for color: Color in by_color:
		var seen := {}
		var p := PackedVector3Array()
		var nr := PackedVector3Array()
		var idx := PackedInt32Array()
		for tri: int in by_color[color]:
			var mine := flat[tri / 3].normalized()
			if mine == Vector3.ZERO: continue
			for i in [tri, tri + 1, tri + 2]:
				var sum := Vector3.ZERO
				for f in around[v[i].snappedf(.0001)]: if flat[f].normalized().dot(mine) > edge: sum += flat[f]
				sum = sum.normalized() if sum.length() > 0 else mine
				var k := [v[i], sum.snappedf(.001)]
				if not seen.has(k): seen[k] = p.size(); p.append(v[i]); nr.append(sum)
				idx.append(seen[k])
		if idx.is_empty(): continue
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = p
		a[Mesh.ARRAY_NORMAL] = nr
		a[Mesh.ARRAY_INDEX] = idx
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var paint := StandardMaterial3D.new()
		paint.albedo_color = color
		paint.resource_name = color.to_html(false)
		m.surface_set_material(m.get_surface_count() - 1, paint)
	return m
