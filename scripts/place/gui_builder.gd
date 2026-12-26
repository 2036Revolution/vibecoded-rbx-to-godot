@tool
extends RefCounted
## ScreenGuis as Godot controls. UDim2 is the same idea as Godot's anchors and offsets, so places and sizes are exact.

const BOXES := ["Frame", "TextLabel", "TextButton", "TextBox", "ImageLabel", "ImageButton", "ScrollingFrame", "CanvasGroup", "ViewportFrame", "VideoFrame"]

static func screen(c: RefCounted, i: int) -> CanvasLayer:
	var n := CanvasLayer.new()
	n.layer = clampi(int(c.r.prop(i, "DisplayOrder", 0)) + 1, -100, 128)
	n.visible = bool(c.r.prop(i, "Enabled", 1))
	var full := Control.new()
	full.set_anchors_preset(Control.PRESET_FULL_RECT)
	full.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full.name = "Screen"
	n.add_child(full)
	_inside(c, i, full, n)
	c._add(c.made, "ScreenGuis")
	return n

static func _inside(c: RefCounted, i: int, into: Node, other: Node) -> void:
	var names := {"Screen": 0, "Text": 0, "Picture": 0}
	for q in c.r.children[i]:
		var n: Node = _box(c, q) if c.r.cls[q] in BOXES else null
		if n == null:
			if c.r.cls[q].begins_with("UI") and c.r.cls[q] != "UICorner": c._add(c.missing, "Interface layout and style objects (UIListLayout, UIGradient, ...) have no effect")
			n = Node.new()
			c._remember(q, n)
			_inside(c, q, n, n)
			_name(c, n, other, q, names)
			continue
		c._remember(q, n)
		_inside(c, q, n, n)
		_name(c, n, into, q, names)

static func _name(c: RefCounted, n: Node, into: Node, i: int, names: Dictionary) -> void:
	var base: String = c.r.text(i, "Name").validate_node_name().strip_edges()
	if base == "": base = c.r.cls[i]
	var pick := base
	var k := 1
	while names.has(pick): k += 1; pick = "%s_%d" % [base, k]
	names[pick] = 0
	n.name = pick
	if pick != c.r.text(i, "Name"): n.set_meta("roblox_name", c.r.text(i, "Name"))
	into.add_child(n)

static func _place(n: Control, at: Array, size: Array, pin: Vector2) -> void:
	n.anchor_left = at[0] - pin.x * size[0]
	n.anchor_right = n.anchor_left + size[0]
	n.offset_left = at[1] - pin.x * size[1]
	n.offset_right = n.offset_left + size[1]
	n.anchor_top = at[2] - pin.y * size[2]
	n.anchor_bottom = n.anchor_top + size[2]
	n.offset_top = at[3] - pin.y * size[3]
	n.offset_bottom = n.offset_top + size[3]
	n.grow_horizontal = Control.GROW_DIRECTION_BOTH
	n.grow_vertical = Control.GROW_DIRECTION_BOTH

static func _box(c: RefCounted, i: int) -> Control:
	var r = c.r
	var kind: String = r.cls[i]
	var n: Control
	match kind:
		"TextButton", "ImageButton": n = Button.new()
		"TextBox": n = LineEdit.new()
		_: n = Panel.new()
	_place(n, r.prop(i, "Position", [0.0, 0, 0.0, 0]), r.prop(i, "Size", [0.0, 100, 0.0, 100]), r.prop(i, "AnchorPoint", Vector2.ZERO))
	n.visible = bool(r.prop(i, "Visible", 1))
	n.z_index = clampi(int(r.prop(i, "ZIndex", 1)), -4096, 4096)
	n.rotation_degrees = r.prop(i, "Rotation", 0.0)
	n.clip_contents = bool(r.prop(i, "ClipsDescendants", 0))
	if not r.prop(i, "Active", 0) and n is Panel: n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := StyleBoxFlat.new()
	back.bg_color = Color(r.prop(i, "BackgroundColor3", Color.WHITE), 1 - clampf(r.prop(i, "BackgroundTransparency", 0.0), 0, 1))
	back.set_border_width_all(clampi(int(r.prop(i, "BorderSizePixel", 0)), 0, 50))
	back.border_color = Color(r.prop(i, "BorderColor3", Color.BLACK), back.bg_color.a)
	for q in r.children[i]:
		if r.cls[q] != "UICorner": continue
		var u: Array = r.prop(q, "CornerRadius", [0.0, 8])
		var side: Array = r.prop(i, "Size", [0.0, 100, 0.0, 100])
		back.set_corner_radius_all(int(u[1] + u[0] * minf(side[1], side[3])))
		back.set_border_width_all(0)
	if n is Panel: n.add_theme_stylebox_override("panel", back)
	else: for s in ["normal", "hover", "pressed", "focus", "disabled", "read_only"]: n.add_theme_stylebox_override(s, back)
	if kind.begins_with("Text"): _text(c, i, n)
	if kind.begins_with("Image"):
		var id: String = c._id(i, ["ImageContent", "Image"])
		var t: Texture2D = c.picture(id)
		if t:
			var p := TextureRect.new()
			p.texture = t
			p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			p.set_anchors_preset(Control.PRESET_FULL_RECT)
			p.mouse_filter = Control.MOUSE_FILTER_IGNORE
			p.modulate = Color(r.prop(i, "ImageColor3", Color.WHITE), 1 - clampf(r.prop(i, "ImageTransparency", 0.0), 0, 1))
			p.name = "Picture"
			n.add_child(p)
		elif id != "": c._add(c.missing, "Interface pictures without their file stay blank")
	if kind in ["ScrollingFrame", "ViewportFrame", "VideoFrame"]: c._add(c.missing, "ScrollingFrame, ViewportFrame and VideoFrame are plain boxes")
	c._add(c.made, "interface boxes")
	return n

static func _text(c: RefCounted, i: int, n: Control) -> void:
	var r = c.r
	var t: Control = n
	var color := Color(r.prop(i, "TextColor3", Color.BLACK), 1 - clampf(r.prop(i, "TextTransparency", 0.0), 0, 1))
	if n is LineEdit:
		n.text = r.text(i, "Text")
		n.placeholder_text = r.text(i, "PlaceholderText")
	else:
		t = Label.new()
		t.set_anchors_preset(Control.PRESET_FULL_RECT)
		t.text = r.text(i, "Text")
		t.name = "Text"
		t.horizontal_alignment = [HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_RIGHT, HORIZONTAL_ALIGNMENT_CENTER][clampi(int(r.prop(i, "TextXAlignment", 2)), 0, 2)]
		t.vertical_alignment = clampi(int(r.prop(i, "TextYAlignment", 1)), 0, 2)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if r.prop(i, "TextWrapped", 0) else TextServer.AUTOWRAP_OFF
		t.clip_text = true
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		n.add_child(t)
	t.add_theme_color_override("font_color", color)
	t.add_theme_font_size_override("font_size", clampi(int(r.prop(i, "TextSize", 14.0)), 1, 400))
	if r.prop(i, "TextScaled", 0): c._add(c.missing, "TextScaled texts keep their normal TextSize")
	c._add(c.missing, "Texts use Godot's font instead of the Roblox font")
