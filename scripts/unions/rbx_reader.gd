@tool
extends RefCounted
## Reads Roblox binary files (.rbxl / .rbxm) into simple column tables.

const WANT := ["Name", "CFrame", "size", "Size", "Color3uint8", "shape", "Shape", "InitialSize", "UsePartColor", "AssetId",
	"MeshData", "MeshData2", "ChildData", "ChildData2"]

var error := ""
var cls := PackedStringArray()     # class name per instance
var parent := PackedInt32Array()   # parent index per instance, -1 = top
var children: Array = []           # child indices per instance
var columns := {}                  # type number -> { prop -> values }
var kind := PackedInt32Array()     # type number per instance. Two types may have the same class name
var row := PackedInt32Array()      # row of the instance in its class columns
var _types := {}
var _index := {}
var _shared: Array = []
var _b: PackedByteArray
var _p := 0

func prop(i: int, name: String, fallback = null):
	var c: Dictionary = columns[kind[i]]
	return c[name][row[i]] if c.has(name) else fallback

func text(i: int, name: String) -> String:
	var v = prop(i, name)
	return (v as PackedByteArray).get_string_from_utf8() if v is PackedByteArray else ""

func load_file(path: String) -> bool: return load_bytes(FileAccess.get_file_as_bytes(path))

func load_bytes(f: PackedByteArray) -> bool:
	if f.size() < 32 or f.slice(0, 8).get_string_from_ascii() != "<roblox!":
		error = "Not a binary Roblox file. In Studio, save as .rbxl or .rbxm (not .rbxlx / .rbxmx)."
		return false
	var at := 32
	while at + 16 <= f.size():
		var tag := f.slice(at, at + 4).get_string_from_ascii()
		var packed := f.decode_u32(at + 4)
		var full := f.decode_u32(at + 8)
		at += 16
		if tag.begins_with("END"):
			break
		var raw := f.slice(at, at + (packed if packed > 0 else full))
		at += raw.size()
		if packed > 0:
			if raw.size() > 4 and raw.decode_u32(0) == 0xFD2FB528:
				raw = raw.decompress(full, FileAccess.COMPRESSION_ZSTD)
			else:
				raw = _lz4(raw, full)
		if raw.size() != full:
			error = "The file looks damaged (a block did not unpack)."
			return false
		_b = raw
		_p = 0
		match tag:
			"SSTR": _read_shared()
			"INST": _read_inst()
			"PROP": _read_prop()
			"PRNT": _read_parents()
	_b = PackedByteArray()
	return true

func _u32() -> int:
	_p += 4
	return _b.decode_u32(_p - 4)

func _str() -> PackedByteArray:
	var n := _u32()
	_p += n
	return _b.slice(_p - n, _p)

func _raw32(n: int) -> PackedInt64Array:
	var o := PackedInt64Array()
	o.resize(n)
	var a := _p
	var b := a + n
	var c := b + n
	var d := c + n
	for i in n:
		o[i] = (_b[a + i] << 24) | (_b[b + i] << 16) | (_b[c + i] << 8) | _b[d + i]
	_p += 4 * n
	return o

func _i32(n: int) -> PackedInt64Array:
	var o := _raw32(n)
	for i in n:
		o[i] = (o[i] >> 1) ^ -(o[i] & 1)
	return o

func _f32(n: int) -> PackedFloat32Array:
	var o := _raw32(n)
	var bytes := PackedByteArray()
	bytes.resize(4 * n)
	for i in n:
		bytes.encode_u32(4 * i, (o[i] >> 1) | ((o[i] & 1) << 31))
	return bytes.to_float32_array()

func _refs(n: int) -> PackedInt64Array:
	var o := _i32(n)
	for i in range(1, n):
		o[i] += o[i - 1]
	return o

func _read_shared() -> void:
	_u32()
	for i in _u32():
		_p += 16
		_shared.append(_str())

func _read_inst() -> void:
	var id := _u32()
	var name := _str().get_string_from_utf8()
	_p += 1
	var n := _u32()
	var ids := _refs(n)
	_types[id] = [name, n]
	columns[id] = {}
	for i in n:
		_index[ids[i]] = cls.size()
		cls.append(name)
		kind.append(id)
		row.append(i)
		parent.append(-1)
		children.append(PackedInt32Array())

func _read_parents() -> void:
	_p += 1
	var n := _u32()
	var a := _refs(n)
	var b := _refs(n)
	for i in n:
		if _index.has(b[i]):
			var c: int = _index[a[i]]
			var q: int = _index[b[i]]
			parent[c] = q
			children[q].append(c)

func _read_prop() -> void:
	var id := _u32()
	var t: Array = _types[id]
	var name := _str().get_string_from_utf8()
	if name not in WANT or _p >= _b.size():
		return
	var n: int = t[1]
	var format := _b[_p]
	_p += 1
	var v = _values(format, n)
	if v != null:
		columns[id][name] = v

func _values(format: int, n: int):
	var out := []
	match format:
		1:
			for i in n: out.append(_str())
			return out
		2, 9:
			for i in n: out.append(_b[_p + i])
			return out
		3: return _i32(n)
		4: return _f32(n)
		11, 18: return _raw32(n)
		12:
			var r := _f32(n); var g := _f32(n); var b := _f32(n)
			for i in n: out.append(Color(r[i], g[i], b[i]))
			return out
		14:
			var x := _f32(n); var y := _f32(n); var z := _f32(n)
			for i in n: out.append(Vector3(x[i], y[i], z[i]))
			return out
		16:
			var rot := []
			for i in n:
				var id := _b[_p]
				_p += 1
				if id == 0:
					var m := _b.slice(_p, _p + 36).to_float32_array()
					_p += 36
					rot.append(Basis(Vector3(m[0], m[3], m[6]), Vector3(m[1], m[4], m[7]), Vector3(m[2], m[5], m[8])))
				else:
					rot.append(_axis_basis(id - 1))
			var x := _f32(n); var y := _f32(n); var z := _f32(n)
			for i in n: out.append(Transform3D(rot[i], Vector3(x[i], y[i], z[i])))
			return out
		26:
			for i in n: out.append(Color8(_b[_p + i], _b[_p + n + i], _b[_p + 2 * n + i]))
			return out
		19:      # links to other instances, as our own numbers (-1 = nothing)
			for i in _refs(n): out.append(_index.get(i, -1))
			return out
		28:
			for i in _raw32(n): out.append(_shared[i])
			return out
		32:      # FontFace -> [family, weight]
			for i in n:
				var family := _str().get_string_from_ascii()
				var w := _b.decode_u16(_p)
				_p += 3
				_str()
				out.append([family.get_file().get_basename(), w])
			return out
		34:
			var src := _i32(n)
			var uris := []
			for i in _u32(): uris.append(_str())
			var k := 0
			for i in n:
				if src[i] == 1:
					out.append(uris[k]); k += 1
				else:
					out.append(PackedByteArray())
			return out
	return null

static func _axis_basis(id: int) -> Basis:
	var axes := [Vector3.RIGHT, Vector3.UP, Vector3.BACK, Vector3.LEFT, Vector3.DOWN, Vector3.FORWARD]
	var r0: Vector3 = axes[id / 6]
	var r1: Vector3 = axes[id % 6]
	return Basis(r0, r1, r0.cross(r1))

static func _lz4(s: PackedByteArray, full: int) -> PackedByteArray:
	var o := PackedByteArray()
	var i := 0
	while i < s.size():
		var token := s[i]
		i += 1
		var n := token >> 4
		if n == 15:
			while true:
				n += s[i]; i += 1
				if s[i - 1] != 255: break
		o.append_array(s.slice(i, i + n))
		i += n
		if i >= s.size(): break
		var back := s[i] | (s[i + 1] << 8)
		i += 2
		n = token & 15
		if n == 15:
			while true:
				n += s[i]; i += 1
				if s[i - 1] != 255: break
		n += 4
		var from := o.size() - back
		if back <= 0 or from < 0: return PackedByteArray()
		while n > 0:
			var take := mini(n, o.size() - from)
			o.append_array(o.slice(from, from + take))
			from += take
			n -= take
		if o.size() > full: return PackedByteArray()
	return o
