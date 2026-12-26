@tool
extends RefCounted
## Reads the finished shape that Roblox saves inside some unions, and makes the unit wedge shapes.
## from_union returns null when the data is missing or in a layout it does not know.

const KEY := [86, 46, 110, 88, 49, 32, 48, 4, 52, 105, 12, 119, 12, 1, 94, 0, 26, 96, 55, 105, 29, 82, 43, 7, 79, 36, 89, 101, 83, 4, 122]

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
