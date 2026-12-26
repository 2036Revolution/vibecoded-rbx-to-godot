@tool
extends RefCounted
## Fills an RbxReader from an XML Roblox file (.rbxlx / .rbxmx), with the same values the binary file would give.

static func fill(r: RefCounted, bytes: PackedByteArray) -> bool:
	var p := XMLParser.new()
	if p.open_buffer(bytes) != OK: r.error = "The XML can not be read."; return false
	var open: Array[int] = []          # the items we are inside of
	var kinds := {}                    # class name -> its number
	var by_ref := {}
	var refs := []                     # [column, row, referent]
	var shared := {}
	var shared_at := []                # [column, row, key]
	var inside := false                # in <Properties>
	var ended := false
	while p.read() == OK:
		var type := p.get_node_type()
		if type == XMLParser.NODE_ELEMENT_END:
			match p.get_node_name():
				"Item": if not open.is_empty(): open.pop_back()
				"Properties": inside = false
				"roblox": ended = true
			continue
		if type != XMLParser.NODE_ELEMENT: continue
		var tag := p.get_node_name()
		if tag == "Item":
			var name := p.get_named_attribute_value_safe("class")
			if not kinds.has(name): kinds[name] = kinds.size(); r.columns[kinds[name]] = {}; r._types[kinds[name]] = [name, 0]
			var k: int = kinds[name]
			var i: int = r.cls.size()
			var ref := p.get_named_attribute_value_safe("referent")
			if ref != "": by_ref[ref] = i
			r.cls.append(name)
			r.kind.append(k)
			r.row.append(r._types[k][1])
			r._types[k][1] += 1
			r.children.append(PackedInt32Array())
			r.parent.append(open[-1] if not open.is_empty() else -1)
			if not open.is_empty(): r.children[open[-1]].append(i)
			if not p.is_empty(): open.append(i)
		elif tag == "Properties": inside = not p.is_empty()
		elif tag == "SharedString":
			var key := p.get_named_attribute_value_safe("md5")
			shared[key] = Marshalls.base64_to_raw(_content(p)[""].replace("\n", "").strip_edges())
		elif inside and not open.is_empty():
			var i: int = open[-1]
			var name := p.get_named_attribute_value_safe("name")
			if name == "" or not r.everything and name not in r.WANT: p.skip_section(); continue
			var f := _content(p)
			var v = null
			match tag:
				"Ref": pass
				"SharedString", "NetAssetRef": pass
				_: v = _value(tag, f)
			var column: Dictionary = r.columns[r.kind[i]]
			if not column.has(name): column[name] = []
			var list: Array = column[name]
			while list.size() < r.row[i]: list.append(null)
			list.append(v)
			if tag == "Ref": refs.append([list, r.row[i], f[""].strip_edges()])
			elif tag in ["SharedString", "NetAssetRef"]: shared_at.append([list, r.row[i], f[""].strip_edges()])
			elif v == null and tag not in ["UniqueId", "SecurityCapabilities", "OptionalCoordinateFrame"]: r.skipped[r.cls[i] + "." + name] = tag
	if not ended: r.error = "The file looks damaged (the end is missing)."; return false
	for q in refs: q[0][q[1]] = by_ref.get(q[2], -1)
	for q in shared_at: q[0][q[1]] = shared.get(q[2], PackedByteArray())
	return true

## Reads up to the end of this element: {"" -> its own text, tag -> text of the tags in it}. The first of each tag counts.
static func _content(p: XMLParser) -> Dictionary:
	var o := {"": ""}
	if p.is_empty(): return o
	var stack := [""]
	while p.read() == OK:
		match p.get_node_type():
			XMLParser.NODE_ELEMENT:
				var t := p.get_node_name()
				if p.is_empty(): continue
				if o.has(t): t = stack[-1] + "." + t          # "max.X": the second X
				stack.append(t if not o.has(t) else "?")
				if not o.has(t): o[t] = ""
			XMLParser.NODE_ELEMENT_END:
				if stack.size() == 1: return o
				stack.pop_back()
			XMLParser.NODE_TEXT:
				if stack[-1] != "?": o[stack[-1]] += p.get_node_data()
			XMLParser.NODE_CDATA:
				if stack[-1] != "?": o[stack[-1]] += p.get_node_name()
	return o

static func _f(d: Dictionary, k: String) -> float: return _number(d.get(k, "0"))

static func _number(s: String) -> float:
	s = s.strip_edges()
	return INF if s == "INF" else -INF if s == "-INF" else NAN if s.to_upper() == "NAN" else s.to_float()

static func _v3(d: Dictionary) -> Vector3: return Vector3(_f(d, "X"), _f(d, "Y"), _f(d, "Z"))

static func _value(tag: String, d: Dictionary):
	var t: String = d[""]
	match tag:
		"string", "ProtectedString": return t.to_utf8_buffer()
		"BinaryString": return Marshalls.base64_to_raw(t.replace("\n", "").strip_edges())
		"Content", "ContentId": return (d.get("url", d.get("uri", "")) as String).strip_edges().to_utf8_buffer()
		"bool": return 1 if t.strip_edges() == "true" else 0
		"int", "int64", "token", "BrickColor": return t.strip_edges().to_int()
		"float", "double": return _number(t)
		"Vector3", "Vector3int16": return _v3(d)
		"Vector2": return Vector2(_f(d, "X"), _f(d, "Y"))
		"UDim": return [_f(d, "S"), int(_f(d, "O"))]
		"UDim2": return [_f(d, "XS"), int(_f(d, "XO")), _f(d, "YS"), int(_f(d, "YO"))]
		"Color3": return Color(_f(d, "R"), _f(d, "G"), _f(d, "B"))
		"Color3uint8":
			var n := t.strip_edges().to_int()
			return Color8((n >> 16) & 255, (n >> 8) & 255, n & 255)
		"CoordinateFrame", "OptionalCoordinateFrame":
			if not d.has("R00"): return null
			return Transform3D(Basis(Vector3(_f(d, "R00"), _f(d, "R10"), _f(d, "R20")), Vector3(_f(d, "R01"), _f(d, "R11"), _f(d, "R21")), Vector3(_f(d, "R02"), _f(d, "R12"), _f(d, "R22"))), _v3(d))
		"NumberSequence", "ColorSequence":
			var w := t.split(" ", false)
			var wide := 3 if tag == "NumberSequence" else 5
			var o := []
			for i in range(0, w.size() - wide + 1, wide): o.append(Array(w.slice(i, i + wide)).map(_number))
			return o
		"NumberRange":
			var w := t.split(" ", false)
			return Vector2(_number(w[0]), _number(w[1])) if w.size() > 1 else null
		"PhysicalProperties":
			if d.get("CustomPhysics", "false").strip_edges() != "true": return []
			var o := ["Density", "Friction", "Elasticity", "FrictionWeight", "ElasticityWeight"].map(func(k): return _f(d, k))
			if d.has("AcousticAbsorption"): o.append(_f(d, "AcousticAbsorption"))
			return o
		"Font": return [(d.get("url", "") as String).get_file().get_basename(), int(_f(d, "Weight"))]
		"Rect2D":
			var a := Vector2(_f(d, "X"), _f(d, "Y"))
			return Rect2(a, Vector2(_f(d, "max.X"), _f(d, "max.Y")) - a)
		"Ray": return [_v3(d), Vector3(_f(d, "direction.X"), _f(d, "direction.Y"), _f(d, "direction.Z"))]
		"Axes": return int(_f(d, "axes"))
		"Faces": return int(_f(d, "faces"))
	return null
