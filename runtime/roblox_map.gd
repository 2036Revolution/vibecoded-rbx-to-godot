extends Node3D
## Makes every part with collision solid when the game starts, without a node for each of them.

const CHUNK := 128.0
static var _made := {}
var _bodies := {}

func _enter_tree() -> void: if has_meta("roblox_usual"): add_to_group("roblox_usual")

func _ready() -> void:
	var todo: Array[Node] = [self]
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		todo.append_array(n.get_children())
		if not n.has_meta("solid") or not n is Node3D: continue
		var at: Transform3D = n.global_transform * (n.get_meta("solid_at") as Transform3D)
		var what: Array = n.get_meta("solid")
		if what[0] == "cylinder": at.basis = at.basis * Basis(Vector3.BACK, PI / 2)          # Roblox cylinders lie along X
		var s := shape_of(what)
		if s: PhysicsServer3D.body_add_shape(_body(at.origin), s.get_rid(), Transform3D(at.basis.orthonormalized(), at.origin))
	for b in _bodies.values(): PhysicsServer3D.body_set_space(b, get_world_3d().space)

func _body(at: Vector3) -> RID:
	var k := (at / CHUNK).floor()
	if not _bodies.has(k):
		_bodies[k] = PhysicsServer3D.body_create()
		PhysicsServer3D.body_set_mode(_bodies[k], PhysicsServer3D.BODY_MODE_STATIC)
	return _bodies[k]

func _exit_tree() -> void:
	for b in _bodies.values(): PhysicsServer3D.free_rid(b)
	_bodies.clear()

static func shape_of(what: Array) -> Shape3D:
	if _made.has(what): return _made[what]
	var s: Shape3D
	match what[0]:
		"box":
			s = BoxShape3D.new()
			s.size = (what[1] as Vector3).max(Vector3.ONE * .01)
		"ball":
			s = SphereShape3D.new()
			s.radius = maxf(what[1], .01)
		"cylinder":
			s = CylinderShape3D.new()
			s.radius = maxf(what[1], .01)
			s.height = maxf(what[2], .01)
		_:
			var f: PackedVector3Array = (what[1] as Mesh).get_faces()
			for i in f.size(): f[i] *= what[2] as Vector3
			if f.is_empty(): return null
			if what[0] == "hull":
				s = ConvexPolygonShape3D.new()
				s.points = f
			else:
				s = ConcavePolygonShape3D.new()
				s.backface_collision = true
				s.set_faces(f)
	_made[what] = s
	return s
