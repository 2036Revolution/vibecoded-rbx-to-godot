@tool
extends RefCounted
## Reads Roblox's own .mesh files (highest detail).

static var why := ""

static func read(b: PackedByteArray) -> ArrayMesh:
	why = "not a Roblox mesh"
	var head := b.slice(0, 13).get_string_from_ascii()
	if not head.begins_with("version ") or b.size() < 30: return null
	var big := head.substr(8, 1).to_int()
	var o := b.find(10) + 1
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var f := PackedInt32Array()
	var lods := PackedInt32Array()
	if big == 1:
		var num := PackedFloat32Array()
		var text := b.slice(o).get_string_from_ascii()
		for bit in text.substr(text.find("[")).replace("[", " ").replace("]", " ").replace(",", " ").split(" ", false): num.append(bit.to_float())
		var half := .5 if head.substr(10, 2) == "00" else 1.0
		for i in range(0, num.size() - 8, 9):
			f.append(v.size())
			v.append(Vector3(num[i], num[i + 1], num[i + 2]) * half)
			n.append(Vector3(num[i + 3], num[i + 4], num[i + 5]))
			uv.append(Vector2(num[i + 6], 1 - num[i + 7]))
	elif big <= 5:
		var size := b.decode_u16(o)
		var stride := 40
		var nl := 0
		var bones := 0
		var nv := 0
		var nf := 0
		match big:
			2: stride = b[o + 2]; nv = b.decode_u32(o + 4); nf = b.decode_u32(o + 8)
			3: stride = b[o + 2]; nl = b.decode_u16(o + 6); nv = b.decode_u32(o + 8); nf = b.decode_u32(o + 12)
			_: nv = b.decode_u32(o + 4); nf = b.decode_u32(o + 8); nl = b.decode_u16(o + 12); bones = b.decode_u16(o + 14)
		o += size
		if stride < 32 or o + nv * stride + nf * 12 > b.size(): why = "the file is damaged"; return null
		_corners(b, o, stride, nv, v, n, uv)
		o += nv * stride + (8 * nv if bones > 0 else 0)
		f = b.slice(o, o + nf * 12).to_int32_array()
		o += nf * 12
		if nl > 0: lods = b.slice(o, o + nl * 4).to_int32_array()
	elif big <= 7:
		while o + 16 <= b.size():
			var name := b.slice(o, o + 8).get_string_from_ascii()
			var ver := b.decode_u32(o + 8)
			var size := b.decode_u32(o + 12)
			o += 16
			if name == "COREMESH":
				if ver != 1: why = "this mesh is packed in a way that Godot can not read"; return null
				var nv := b.decode_u32(o)
				_corners(b, o + 4, 40, nv, v, n, uv)
				var at := o + 4 + nv * 40
				f = b.slice(at + 4, at + 4 + b.decode_u32(at) * 12).to_int32_array()
			elif name == "LODS": lods = b.slice(o + 7, o + 7 + b.decode_u32(o + 3) * 4).to_int32_array()
			o += size
	else: why = "mesh version %d is too new" % big; return null
	if lods.size() > 1 and lods[1] > lods[0] and lods[1] * 3 <= f.size(): f = f.slice(lods[0] * 3, lods[1] * 3)
	if f.is_empty() or f.size() % 3 != 0: why = "there are no faces in it"; return null
	for i in f: if i < 0 or i >= v.size(): why = "the file is damaged"; return null
	for i in range(0, f.size(), 3):          # Godot winds faces the other way
		var t := f[i + 1]
		f[i + 1] = f[i + 2]
		f[i + 2] = t
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = f
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.set_meta("kind", "exact")
	why = ""
	return m

static func _corners(b: PackedByteArray, o: int, stride: int, count: int, v: PackedVector3Array, n: PackedVector3Array, uv: PackedVector2Array) -> void:
	for i in count:
		var p := o + i * stride
		v.append(Vector3(b.decode_float(p), b.decode_float(p + 4), b.decode_float(p + 8)))
		n.append(Vector3(b.decode_float(p + 12), b.decode_float(p + 16), b.decode_float(p + 20)))
		uv.append(Vector2(b.decode_float(p + 24), b.decode_float(p + 28)))
