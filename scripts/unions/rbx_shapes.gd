@tool
extends RefCounted
## Reads the finished shape that Roblox saves inside some unions, and makes the unit wedge shapes.
## from_union returns null when the data is missing or in a layout it does not know.

const KEY := [86, 46, 110, 88, 49, 32, 48, 4, 52, 105, 12, 119, 12, 1, 94, 0, 26, 96, 55, 105, 29, 82, 43, 7, 79, 36, 89, 101, 83, 4, 122]

## Collision shape: always in the file. Close to the real shape, built from convex pieces.
static func from_physics(data: PackedByteArray) -> ArrayMesh:
	if data.size() < 16 or data.decode_u32(6) != 8 or data.decode_u32(12) != 0xFD2FB528:
		return null
	var z := data.slice(12)
	var o := 5 if z[4] & 32 else 6
	var full := 0
	match z[4] >> 6:
		0: full = z[o] if z[4] & 32 else 0
		1: full = z.decode_u16(o) + 256
		2: full = z.decode_u32(o)
	if full < 60 or full > 1 << 28:
		return null
	var d := z.decompress(full, FileAccess.COMPRESSION_ZSTD)
	if d.size() < 60:
		return null
	var hulls := d.decode_u32(0)
	var vert_count := d.decode_u32(4)
	var extra := d.decode_u32(20)
	var bit_count := d.decode_u32(24)
	var bit_bytes := d.decode_u32(28)
	var vert_bytes := d.decode_u32(32)
	if 60 + extra + bit_bytes + vert_bytes != d.size() or vert_bytes != vert_count * 12:
		return null
	var bits := PackedByteArray()
	bits.resize(bit_count)
	var k := 0
	var at := 60 + extra
	while k < bit_count:
		var word := d.decode_u32(at)
		at += 4
		var n := mini(32, bit_count - k)
		for j in n:
			bits[k + j] = (word >> (n - 1 - j)) & 1
		k += n
	var f := d.slice(d.size() - vert_bytes).to_float32_array()
	var out := PackedVector3Array()
	var base := 0
	k = 0
	for h in hulls:
		# One closed convex piece: C=0 S=100 R=101 L=110 E=111
		var ops := PackedByteArray()
		var open := 1
		var verts := 3
		while open > 0:
			if k >= bit_count:
				return null
			if bits[k] == 0:
				ops.append(0)
				verts += 1
				k += 1
				continue
			if k + 2 >= bit_count:
				return null
			var op := 1 + bits[k + 1] * 2 + bits[k + 2]
			k += 3
			ops.append(op)
			if op == 1: open += 1
			elif op == 4: open -= 1
		if (base + verts) * 3 > f.size():
			return null
		var tris := _hull_triangles(ops)
		if tris.is_empty():
			return null
		for t in tris:
			var q := 3 * (base + t)
			out.append(Vector3(f[q], f[q + 1], f[q + 2]))
		base += verts
	return _flat(out)

static func _hull_triangles(ops: PackedByteArray) -> PackedInt32Array:
	var delta := [1, 1, -1, -1, -3]
	var span := {}
	var waiting := []
	for i in ops.size():
		for w in waiting: w[1] += delta[ops[i]]
		if ops[i] == 1:
			waiting.append([i, 0])
		elif ops[i] == 4 and not waiting.is_empty():
			var w: Array = waiting.pop_back()
			span[w[0]] = -w[1]
	# The loop is a ring; loop[0] -> loop[1] is the edge the next triangle sits on.
	var tris := PackedInt32Array([0, 2, 1])
	var loop := PackedInt32Array([0, 2, 1])
	var stack := []
	var fresh := 3
	for i in ops.size():
		var a := loop[0]
		var b := loop[1]
		match ops[i]:
			0:
				tris.append_array([b, a, fresh])
				loop[0] = fresh
				loop.append(a)
				fresh += 1
			1:
				var n: int = span[i]
				if n < 3 or n >= loop.size(): return PackedInt32Array()
				var v := loop[n]
				tris.append_array([b, a, v])
				var left := PackedInt32Array([a])
				left.append_array(loop.slice(n))
				stack.append(left)
				loop = loop.slice(0, n)
				loop[0] = v
			2:
				tris.append_array([b, a, loop[2]])
				loop.remove_at(1)
			3:
				var v := loop[loop.size() - 1]
				tris.append_array([b, a, v])
				loop.remove_at(loop.size() - 1)
				loop.remove_at(0)
				loop.insert(0, v)
			4:
				if loop.size() != 3: return PackedInt32Array()
				tris.append_array([b, a, loop[2]])
				loop = stack.pop_back() if not stack.is_empty() else PackedInt32Array()
	return tris

static func _flat(v: PackedVector3Array) -> ArrayMesh:
	if v.size() < 3:
		return null
	var n := PackedVector3Array()
	n.resize(v.size())
	for i in range(0, v.size(), 3):
		var c := (v[i + 2] - v[i]).cross(v[i + 1] - v[i]).normalized()
		n[i] = c; n[i + 1] = c; n[i + 2] = c
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

## Exact union mesh. Only some unions carry it in the file.
static func from_union(data: PackedByteArray) -> ArrayMesh:
	if data.size() < 60:
		return null
	var version := data[6] ^ KEY[6]
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array()
	var nrm := PackedVector3Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	if version == 2 or version == 4:
		var d := data.duplicate()
		for i in d.size():
			d[i] = d[i] ^ KEY[i % 31]
		var count := d.decode_u32(42)
		var stride := d.decode_u32(46)
		var end := 50 + count * stride
		if stride != 84 or end + 4 > d.size(): return null
		for i in count:
			var o := 50 + i * stride
			v.append(Vector3(d.decode_float(o), d.decode_float(o + 4), d.decode_float(o + 8)))
			nrm.append(Vector3(d.decode_float(o + 12), d.decode_float(o + 16), d.decode_float(o + 20)))
			col.append(Color8(d[o + 24], d[o + 25], d[o + 26], d[o + 27]))
		var total := d.decode_u32(end)
		var use := total
		var tail := end + 4 + total * 4
		if tail + 12 <= d.size():
			use = d.decode_u32(tail + 8)   # first detail level only
		if use > total or tail > d.size(): return null
		idx = d.slice(end + 4, end + 4 + use * 4).to_int32_array()
	elif version == 5:
		var d := data
		var o := 10
		var count := d.decode_u16(o)
		o += 2
		for i in count:
			v.append(Vector3(d.decode_float(o), d.decode_float(o + 4), d.decode_float(o + 8)))
			o += 12
		if d.decode_u16(o) != count or d.decode_u32(o + 2) != count * 6: return null
		o += 6
		for i in count:
			nrm.append((Vector3(d.decode_u16(o), d.decode_u16(o + 2), d.decode_u16(o + 4)) / 32767.0 - Vector3.ONE).normalized())
			o += 6
		var c := d.decode_u16(o)
		o += 2
		if c != count: return null
		for i in count:
			col.append(Color8(d[o], d[o + 1], d[o + 2], d[o + 3]))
			o += 4
		o += 2 + d.decode_u16(o)
		o += 2 + d.decode_u16(o) * 8
		o += 6 + d.decode_u16(o) * 6
		var total := d.decode_u32(o)
		var size := d.decode_u32(o + 4)
		o += 8
		var stop := o + size
		if stop > d.size(): return null
		var cur := 0
		while o < stop:
			var b := d[o]
			if b < 128:
				cur += b - 128 if b >= 64 else b
				o += 1
			else:
				var x := ((b & 127) << 16) | (d[o + 1] << 8) | d[o + 2]
				cur += x - (1 << 23) if x >= (1 << 22) else x
				o += 3
			idx.append(cur & 0x7FFFFF)
		if idx.size() != total: return null
		if o < d.size() and d[o] >= 2:
			idx = idx.slice(0, d.decode_u32(o + 5))
	else:
		return null
	if idx.is_empty() or idx.size() % 3 != 0: return null
	for i in idx:
		if i < 0 or i >= v.size(): return null
	for i in range(0, idx.size(), 3):   # Godot winds faces the other way
		var t := idx[i + 1]
		idx[i + 1] = idx[i + 2]
		idx[i + 2] = t
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = nrm
	a[Mesh.ARRAY_COLOR] = col
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

## Unit shapes, 1 x 1 x 1, for normal parts.
static func wedge() -> ArrayMesh:
	# Low edge at the front (-Z), full height at the back (+Z).
	var a := Vector3(-.5, -.5, -.5); var b := Vector3(.5, -.5, -.5)
	var c := Vector3(-.5, -.5, .5); var d := Vector3(.5, -.5, .5)
	var e := Vector3(-.5, .5, .5); var f := Vector3(.5, .5, .5)
	return _solid([[a, b, d, c], [c, d, f, e], [a, b, f, e], [a, c, e], [b, d, f]])

static func corner_wedge() -> ArrayMesh:
	# Peak above the right / front corner.
	var a := Vector3(-.5, -.5, -.5); var b := Vector3(.5, -.5, -.5)
	var c := Vector3(-.5, -.5, .5); var d := Vector3(.5, -.5, .5)
	var t := Vector3(.5, .5, -.5)
	return _solid([[a, b, d, c], [a, b, t], [b, d, t], [d, c, t], [c, a, t]])

static func _solid(faces: Array) -> ArrayMesh:
	var mid := Vector3.ZERO
	var count := 0
	for f in faces:
		for p in f: mid += p; count += 1
	mid /= count
	var out := PackedVector3Array()
	for f in faces:
		for i in range(1, f.size() - 1):
			var p: Vector3 = f[0]; var q: Vector3 = f[i]; var r: Vector3 = f[i + 1]
			if (r - p).cross(q - p).dot(p - mid) < 0: out.append_array([p, r, q])
			else: out.append_array([p, q, r])
	return _flat(out)
